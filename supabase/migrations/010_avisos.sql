-- 010: avisos no celular (web push). Só recebe quem tocou em "Quero receber".
-- Nada aqui é lido direto pelo app: ligar e desligar passam por funções; o envio é feito pela função "avisos".
create extension if not exists pg_cron;
create extension if not exists pg_net;

create table if not exists public.avisos_config (
  id            int primary key default 1 check (id = 1),
  vapid_publica text,
  vapid_privada text,
  segredo       text not null default encode(extensions.gen_random_bytes(32), 'hex')
);
insert into public.avisos_config (id) values (1) on conflict do nothing;

create table if not exists public.avisos_aparelhos (
  endpoint  text primary key check (length(endpoint) < 1000 and endpoint ~ '^https://([a-z0-9-]+\.)*(push\.apple\.com|fcm\.googleapis\.com|push\.services\.mozilla\.com|notify\.windows\.com)/'),
  user_id   uuid not null references auth.users(id) on delete cascade,
  p256dh    text not null check (length(p256dh) < 200),
  auth      text not null check (length(auth) < 100),
  criado_em timestamptz not null default now()
);
create index if not exists avisos_aparelhos_user_idx on public.avisos_aparelhos (user_id);

create table if not exists public.avisos_envios (
  user_id    uuid not null references auth.users(id) on delete cascade,
  chave      text not null,
  enviado_em timestamptz not null default now(),
  primary key (user_id, chave)
);

alter table public.avisos_config    enable row level security;
alter table public.avisos_aparelhos enable row level security;
alter table public.avisos_envios    enable row level security;
revoke all on public.avisos_config, public.avisos_aparelhos, public.avisos_envios from anon, authenticated;
grant all on public.avisos_config, public.avisos_aparelhos, public.avisos_envios to service_role;

create or replace function public.ligar_aviso(p_endpoint text, p_p256dh text, p_auth text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'entre na conta'; end if;
  insert into public.avisos_aparelhos (endpoint, user_id, p256dh, auth) values (p_endpoint, auth.uid(), p_p256dh, p_auth)
  on conflict (endpoint) do update set user_id = excluded.user_id, p256dh = excluded.p256dh, auth = excluded.auth, criado_em = now();
  delete from public.avisos_aparelhos where user_id = auth.uid() and endpoint not in
    (select a.endpoint from public.avisos_aparelhos a where a.user_id = auth.uid() order by a.criado_em desc limit 5);
end $$;

create or replace function public.desligar_aviso(p_endpoint text)
returns void language sql security definer set search_path = '' as $$
  delete from public.avisos_aparelhos where endpoint = p_endpoint and user_id = auth.uid();
$$;

-- quem recebe: tem aparelho ligado, fez 3 preparos ou mais no mês e ainda não recebeu
create or replace function public.avisos_do_mes()
returns table (user_id uuid, endpoint text, p256dh text, auth text) language sql stable security definer set search_path = '' as $$
  with m as (select date_trunc('month', now() at time zone 'America/Sao_Paulo') as ini)
  select a.user_id, a.endpoint, a.p256dh, a.auth
    from public.avisos_aparelhos a join public.user_state s on s.user_id = a.user_id, m
   where not exists (select 1 from public.avisos_envios e where e.user_id = a.user_id and e.chave = 'mes-' || to_char(m.ini, 'YYYY-MM'))
     and (select count(*) from jsonb_array_elements(case when jsonb_typeof(s.state->'diary') = 'array' then s.state->'diary' else '[]'::jsonb end) d
           where jsonb_typeof(d->'at') = 'number' and to_timestamp((d->>'at')::numeric / 1000) at time zone 'America/Sao_Paulo' >= m.ini) >= 3;
$$;

-- roda todo dia às 10h de Brasília e só age no penúltimo dia do mês
create or replace function public.disparar_aviso_mes(p_forcar boolean default false)
returns bigint language plpgsql security definer set search_path = '' as $$
declare hoje date := (now() at time zone 'America/Sao_Paulo')::date; seg text; r bigint;
begin
  if not p_forcar and hoje <> (date_trunc('month', hoje) + interval '1 month - 2 days')::date then return null; end if;
  select segredo into seg from public.avisos_config where id = 1;
  select net.http_post(
    url := 'https://skdsxymoeikfjuwxikkx.supabase.co/functions/v1/avisos',
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-segredo', seg),
    body := '{"acao":"mes"}'::jsonb, timeout_milliseconds := 60000) into r;
  delete from public.avisos_envios where enviado_em < now() - interval '90 days';
  return r;
end $$;

revoke execute on function public.ligar_aviso(text, text, text), public.desligar_aviso(text) from public, anon;
grant  execute on function public.ligar_aviso(text, text, text), public.desligar_aviso(text) to authenticated;
revoke execute on function public.avisos_do_mes(), public.disparar_aviso_mes(boolean) from public, anon, authenticated;
grant  execute on function public.avisos_do_mes() to service_role;

select cron.schedule('aviso-do-mes', '0 13 * * *', 'select public.disparar_aviso_mes()');
