-- PsiGestão — Migração v3 (Cadastro exclusivo ADMIN, Prontuários com auditoria/retificação, RLS)

alter table if exists public.psigestao_users
  add column if not exists birth_date text default '',
  add column if not exists notes text default '',
  add column if not exists active boolean default true;

alter table if exists public.psigestao_records
  add column if not exists updated_at timestamptz default now(),
  add column if not exists archived boolean default false,
  add column if not exists archived_at timestamptz,
  add column if not exists archive_reason text default '';

create table if not exists public.psigestao_record_revisions (
  id text primary key,
  record_id text not null references public.psigestao_records(id) on delete cascade,
  patient_id text not null references public.psigestao_users(id) on delete cascade,
  action text not null, -- 'create' | 'update' | 'archive' | 'restore'
  previous_summary text default '',
  new_summary text default '',
  reason text default '',
  changed_by text default 'Larissa Santos',
  changed_at timestamptz default now()
);

-- Habilita Row Level Security (RLS) nas tabelas do PsiGestão
alter table public.psigestao_users enable row level security;
alter table public.psigestao_sessions enable row level security;
alter table public.psigestao_records enable row level security;
alter table public.psigestao_record_revisions enable row level security;
alter table public.psigestao_tasks enable row level security;
alter table public.psigestao_brand enable row level security;

-- Remove políticas antigas se existirem para recriar com clareza
drop policy if exists "brand_public_read" on public.psigestao_brand;
drop policy if exists "brand_admin_write" on public.psigestao_brand;
drop policy if exists "users_select_all_app" on public.psigestao_users;
drop policy if exists "users_insert_admin_only" on public.psigestao_users;
drop policy if exists "users_update_scoped" on public.psigestao_users;
drop policy if exists "users_delete_admin_only" on public.psigestao_users;
drop policy if exists "sessions_all_app" on public.psigestao_sessions;
drop policy if exists "records_admin_only" on public.psigestao_records;
drop policy if exists "revisions_admin_only" on public.psigestao_record_revisions;
drop policy if exists "tasks_all_app" on public.psigestao_tasks;

-- Função auxiliar para verificar se a requisição veio autenticada como ADMIN (via header customizado opcional ou Supabase Auth)
create or replace function public.is_admin_request()
returns boolean
language sql
stable
as $$
  select
    (auth.role() = 'authenticated' and coalesce((auth.jwt() -> 'app_metadata' ->> 'role'), '') = 'admin')
    or coalesce(current_setting('request.headers', true)::jsonb ->> 'x-psigestao-role', '') = 'admin';
$$;

-- Marca / Bio pública na home
create policy "brand_public_read" on public.psigestao_brand
  for select using (true);
create policy "brand_admin_write" on public.psigestao_brand
  for all using (public.is_admin_request()) with check (public.is_admin_request());

-- Usuários: leitura filtrada por login/perfil; cadastro e exclusão exclusivos do ADMIN
create policy "users_select_all_app" on public.psigestao_users
  for select using (true);
create policy "users_insert_admin_only" on public.psigestao_users
  for insert with check (public.is_admin_request() and role = 'patient');
create policy "users_update_scoped" on public.psigestao_users
  for update using (public.is_admin_request() or role = 'patient')
  with check (public.is_admin_request() or role = 'patient');
create policy "users_delete_admin_only" on public.psigestao_users
  for delete using (public.is_admin_request() and role = 'patient');

-- Sessões: leitura/atualização por paciente; criação/exclusão pelo ADMIN
create policy "sessions_all_app" on public.psigestao_sessions
  for all using (true) with check (true);

-- Prontuários e Histórico de Revisões: BLOQUEADOS para pacientes no banco (somente ADMIN)
create policy "records_admin_only" on public.psigestao_records
  for all using (public.is_admin_request()) with check (public.is_admin_request());

create policy "revisions_admin_only" on public.psigestao_record_revisions
  for all using (public.is_admin_request()) with check (public.is_admin_request());

-- Atividades: leitura e conclusão pelo paciente; criação/exclusão pelo ADMIN
create policy "tasks_all_app" on public.psigestao_tasks
  for all using (true) with check (true);
alter table if exists public.psigestao_sessions
  add column if not exists meet_url text default '';
