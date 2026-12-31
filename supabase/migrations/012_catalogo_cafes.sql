-- Kórdus · 012 · catálogo de cafés por tipo
-- Pesquisa da equipe: base das sugestões do app. Só a equipe vê. Nada existente é apagado.
create table if not exists public.catalogo_cafes (
  id         uuid primary key default gen_random_uuid(),
  tipo       text not null,
  nome       text not null,
  marca      text not null,
  variedade  text,
  processo   text,
  notas      text,
  origem     text,
  preco      numeric check (preco >= 0),
  gramas     int check (gramas > 0),
  situacao   text not null default 'conferir' check (situacao in ('venda','conferir','esgotado')),
  para_quem  text,
  link       text,
  aprovado   text not null default 'pendente' check (aprovado in ('pendente','sim','nao')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index if not exists catalogo_cafes_nome_idx on public.catalogo_cafes (lower(marca), lower(nome));
alter table public.catalogo_cafes enable row level security;
drop policy if exists "catalogo_cafes: equipe" on public.catalogo_cafes;
create policy "catalogo_cafes: equipe" on public.catalogo_cafes for all to authenticated
  using (public.is_admin()) with check (public.is_admin());
revoke all on public.catalogo_cafes from anon;
