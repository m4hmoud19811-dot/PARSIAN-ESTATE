-- PARSIAN ESTATE / Supabase schema
create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text,
 role text not null default 'agent' check (role in ('admin','agent')),
 created_at timestamptz not null default now()
);
create table if not exists public.properties (
 id uuid primary key default gen_random_uuid(),
 title text not null,
 type text not null check (type in ('آپارتمان','مستغلات','کلنگی','زمین')),
 area text not null,
 area_size numeric not null check (area_size > 0),
 price_text text,
 description text,
 image_url text,
 pano_url text,
 status text not null default 'draft' check (status in ('draft','published','archived')),
 created_by uuid references auth.users(id),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
alter table public.profiles enable row level security;
alter table public.properties enable row level security;
drop policy if exists "public read published properties" on public.properties;
create policy "public read published properties" on public.properties for select using (
 status='published' or auth.uid()=created_by or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin')
);
drop policy if exists "agents create properties" on public.properties;
create policy "agents create properties" on public.properties for insert to authenticated with check (
 auth.uid()=created_by and exists(select 1 from public.profiles p where p.id=auth.uid() and p.role in ('admin','agent'))
);
drop policy if exists "owner or admin update properties" on public.properties;
create policy "owner or admin update properties" on public.properties for update to authenticated using (
 auth.uid()=created_by or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin')
) with check (auth.uid()=created_by or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin'));
drop policy if exists "owner or admin delete properties" on public.properties;
create policy "owner or admin delete properties" on public.properties for delete to authenticated using (
 auth.uid()=created_by or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin')
);
drop policy if exists "users read own profile" on public.profiles;
create policy "users read own profile" on public.profiles for select to authenticated using (
 auth.uid()=id or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin')
);
-- Create first user in Supabase Auth, then insert their UUID and role=admin into public.profiles.
-- Never expose the service_role key in browser code.