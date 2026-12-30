-- Kórdus · 011 · mapa de cafeterias e torrefações por estado
-- Lista de pesquisa, separada do funil do clube. Só a equipe vê. Nada existente é apagado.
create table if not exists public.mapa_cafes (
  id         uuid primary key default gen_random_uuid(),
  uf         text not null check (uf in ('AC','AL','AM','AP','BA','CE','DF','ES','GO','MA','MG','MS','MT','PA','PB','PE','PI','PR','RJ','RN','RO','RR','RS','SC','SE','SP','TO')),
  nome       text not null,
  cidade     text,
  bairro     text,
  torra      text not null default 'confirmar' check (torra in ('sim','confirmar')),
  destaque   text,
  instagram  text,
  site       text,
  fonte      text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index if not exists mapa_cafes_nome_idx on public.mapa_cafes (uf, lower(nome));
alter table public.mapa_cafes enable row level security;
drop policy if exists "mapa_cafes: equipe" on public.mapa_cafes;
create policy "mapa_cafes: equipe" on public.mapa_cafes for all to authenticated
  using (public.is_admin()) with check (public.is_admin());
revoke all on public.mapa_cafes from anon;
