-- Финансы: схема Supabase (Postgres)
-- Выполни этот SQL в Supabase: проект -> SQL Editor -> New query -> вставь -> Run.
-- Создаёт две таблицы и включает row level security, чтобы каждый видел только свои строки.

-- ---------- ТРАНЗАКЦИИ ----------
create table if not exists public.transactions (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  occurred_on date not null default current_date,
  kind        text not null check (kind in ('expense','income')),
  amount      numeric(12,2) not null check (amount >= 0),
  currency    text not null default 'GEL' check (currency in ('GEL','USD')),
  category    text,
  note        text,
  created_at  timestamptz not null default now()
);

-- ---------- НАСТРОЙКИ (одна строка на пользователя) ----------
create table if not exists public.settings (
  user_id      uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  start_gel    numeric(12,2) not null default 0,
  start_usd    numeric(12,2) not null default 0,
  default_rate numeric(10,4) not null default 2.7,
  payday_dom   int not null default 5 check (payday_dom between 1 and 28),
  updated_at   timestamptz not null default now()
);

-- ---------- ИНДЕКС ----------
create index if not exists transactions_user_date_idx
  on public.transactions (user_id, occurred_on desc);

-- ---------- ROW LEVEL SECURITY ----------
alter table public.transactions enable row level security;
alter table public.settings     enable row level security;

drop policy if exists "own transactions" on public.transactions;
create policy "own transactions" on public.transactions
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "own settings" on public.settings;
create policy "own settings" on public.settings
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);
