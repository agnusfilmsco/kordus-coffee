-- 009: cópias de segurança do que cada pessoa salvou.
-- Antes de cada gravação, guarda a versão anterior (no máximo uma a cada 6 horas,
-- e sempre que a gravação nova esvaziaria o estoque ou o diário). Some após 30 dias ou com a conta.
create table if not exists public.user_state_copias (
  id        bigint generated always as identity primary key,
  user_id   uuid not null references auth.users(id) on delete cascade,
  state     jsonb not null,
  salvo_em  timestamptz not null default now()
);
create index if not exists user_state_copias_idx on public.user_state_copias (user_id, salvo_em desc);
create index if not exists user_state_copias_data_idx on public.user_state_copias (salvo_em);
alter table public.user_state_copias enable row level security;
revoke all on public.user_state_copias from anon, authenticated;

create or replace function public.guardar_copia_estado()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  tinha boolean; esvaziou boolean;
begin
  tinha := coalesce(old.state->'stock', '{}'::jsonb) <> '{}'::jsonb or coalesce(old.state->'diary', '[]'::jsonb) <> '[]'::jsonb;
  if not tinha or old.state is not distinct from new.state then return new; end if;
  esvaziou := (coalesce(old.state->'stock', '{}'::jsonb) <> '{}'::jsonb and coalesce(new.state->'stock', '{}'::jsonb) = '{}'::jsonb)
           or (coalesce(old.state->'diary', '[]'::jsonb) <> '[]'::jsonb and coalesce(new.state->'diary', '[]'::jsonb) = '[]'::jsonb);
  if esvaziou or not exists (select 1 from public.user_state_copias c where c.user_id = old.user_id and c.salvo_em > now() - interval '6 hours') then
    insert into public.user_state_copias (user_id, state) values (old.user_id, old.state);
    delete from public.user_state_copias where salvo_em < now() - interval '30 days';
  end if;
  return new;
end $$;
revoke execute on function public.guardar_copia_estado() from public, anon, authenticated;

drop trigger if exists guardar_copia_estado on public.user_state;
create trigger guardar_copia_estado before update on public.user_state
  for each row execute function public.guardar_copia_estado();
