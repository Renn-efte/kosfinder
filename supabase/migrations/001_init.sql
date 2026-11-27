-- 001_init.sql
-- Inisialisasi tabel kos dan kebijakan Row Level Security (RLS) untuk KosFinder v1

create extension if not exists pgcrypto;

create table if not exists public.kos (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  nama text not null check (char_length(trim(nama)) > 0),
  area text not null check (char_length(trim(area)) > 0),
  alamat text not null check (char_length(trim(alamat)) > 0),
  harga integer not null check (harga > 0),
  kamar_tersedia integer not null check (kamar_tersedia >= 0),
  fasilitas text[] not null default '{}',
  kontak text not null check (kontak ~ '^[0-9]{8,}$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_kos_created_at on public.kos (created_at desc);
create index if not exists idx_kos_owner_id on public.kos (owner_id);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_kos_updated_at on public.kos;
create trigger trg_kos_updated_at
before update on public.kos
for each row
execute function public.set_updated_at();

alter table public.kos enable row level security;

drop policy if exists "kos_select_public" on public.kos;
create policy "kos_select_public"
on public.kos
for select
to anon, authenticated
using (true);

drop policy if exists "kos_insert_owner" on public.kos;
create policy "kos_insert_owner"
on public.kos
for insert
to authenticated
with check (auth.uid() = owner_id);

drop policy if exists "kos_update_owner" on public.kos;
create policy "kos_update_owner"
on public.kos
for update
to authenticated
using (auth.uid() = owner_id)
with check (auth.uid() = owner_id);

drop policy if exists "kos_delete_owner" on public.kos;
create policy "kos_delete_owner"
on public.kos
for delete
to authenticated
using (auth.uid() = owner_id);
