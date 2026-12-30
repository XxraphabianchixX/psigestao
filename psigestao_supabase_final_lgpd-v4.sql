-- =====================================================================
-- SQL FINAL UNIFICADO E BLINDADO (LGPD) — Portal PsiGestão (v3)
-- Psicóloga: Laryssa Santos
-- Admin exclusivo: admin@laryssasantos.psi.br
-- =====================================================================

-- 0) Atualiza dados do admin existente (sem duplicar e-mail em auth.users)
UPDATE public.psigestao_users
SET name = 'Laryssa Santos',
    email = 'admin@laryssasantos.psi.br'
WHERE role = 'admin';

UPDATE auth.users
SET raw_user_meta_data = COALESCE(raw_user_meta_data, '{}'::jsonb) || '{"name":"Laryssa Santos","role":"admin"}'::jsonb,
    updated_at = now()
WHERE lower(email) = 'admin@laryssasantos.psi.br';

-- 1) Colunas para Primeiro Acesso, Anamnese e Aceite LGPD em public.psigestao_users
ALTER TABLE public.psigestao_users
  ADD COLUMN IF NOT EXISTS birth text DEFAULT '',
  ADD COLUMN IF NOT EXISTS age integer,
  ADD COLUMN IF NOT EXISTS status text DEFAULT 'Ativo',
  ADD COLUMN IF NOT EXISTS senha_trocada boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS anamnese_completa boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS motivo_atendimento text DEFAULT '',
  ADD COLUMN IF NOT EXISTS terapia_anterior text DEFAULT '',
  ADD COLUMN IF NOT EXISTS usa_medicacao text DEFAULT '',
  ADD COLUMN IF NOT EXISTS quais_medicacoes text DEFAULT '',
  ADD COLUMN IF NOT EXISTS lgpd_aceito boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS lgpd_aceito_em timestamptz,
  ALTER COLUMN role SET DEFAULT 'patient';

-- Remove coluna de senha em texto simples (senhas ficam SOMENTE no Supabase Auth)
ALTER TABLE public.psigestao_users
  DROP COLUMN IF EXISTS password;

-- 2) Prontuários (public.psigestao_records)
CREATE TABLE IF NOT EXISTS public.psigestao_records (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  patient_id uuid REFERENCES public.psigestao_users(id) ON DELETE CASCADE,
  content text DEFAULT '',
  summary text DEFAULT '',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE public.psigestao_records
  ADD COLUMN IF NOT EXISTS content text DEFAULT '';

ALTER TABLE public.psigestao_records
  ALTER COLUMN summary DROP NOT NULL,
  ALTER COLUMN summary SET DEFAULT '';

-- 3) Agendamentos (public.psigestao_sessions)
ALTER TABLE public.psigestao_sessions
  ADD COLUMN IF NOT EXISTS meet_link text DEFAULT '';

-- 4) Atividades (public.psigestao_tasks)
CREATE TABLE IF NOT EXISTS public.psigestao_tasks (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  patient_id uuid REFERENCES public.psigestao_users(id) ON DELETE CASCADE,
  title text DEFAULT '',
  description text DEFAULT '',
  due text DEFAULT '',
  status text DEFAULT 'Pendente',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE public.psigestao_tasks
  ADD COLUMN IF NOT EXISTS due text DEFAULT '',
  ADD COLUMN IF NOT EXISTS description text DEFAULT '';

-- 5) RLS Estrito em public.psigestao_users
ALTER TABLE public.psigestao_users ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "users_select_all" ON public.psigestao_users;
DROP POLICY IF EXISTS "users_insert_admin_only" ON public.psigestao_users;
DROP POLICY IF EXISTS "users_update_scoped" ON public.psigestao_users;
DROP POLICY IF EXISTS "users_delete_admin_only" ON public.psigestao_users;
DROP POLICY IF EXISTS "users_select_lgpd" ON public.psigestao_users;
DROP POLICY IF EXISTS "users_insert_lgpd" ON public.psigestao_users;
DROP POLICY IF EXISTS "users_update_lgpd" ON public.psigestao_users;
DROP POLICY IF EXISTS "users_delete_lgpd" ON public.psigestao_users;

CREATE POLICY "users_select_lgpd" ON public.psigestao_users
  FOR SELECT USING (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
    OR id::text = auth.uid()::text
    OR lower(email) = lower(auth.jwt() ->> 'email')
  );

CREATE POLICY "users_insert_lgpd" ON public.psigestao_users
  FOR INSERT WITH CHECK (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  );

CREATE POLICY "users_update_lgpd" ON public.psigestao_users
  FOR UPDATE USING (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
    OR id::text = auth.uid()::text
    OR lower(email) = lower(auth.jwt() ->> 'email')
  )
  WITH CHECK (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
    OR id::text = auth.uid()::text
    OR lower(email) = lower(auth.jwt() ->> 'email')
  );

CREATE POLICY "users_delete_lgpd" ON public.psigestao_users
  FOR DELETE USING (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  );

-- 6) RLS Estrito em public.psigestao_records (Prontuários — SOMENTE Admin)
ALTER TABLE public.psigestao_records ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "records_admin_all" ON public.psigestao_records;
DROP POLICY IF EXISTS "records_select_admin" ON public.psigestao_records;
DROP POLICY IF EXISTS "records_insert_admin" ON public.psigestao_records;
DROP POLICY IF EXISTS "records_update_admin" ON public.psigestao_records;
DROP POLICY IF EXISTS "records_delete_admin" ON public.psigestao_records;

CREATE POLICY "records_admin_all" ON public.psigestao_records
  FOR ALL USING (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  )
  WITH CHECK (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  );

-- 7) RLS Estrito em public.psigestao_sessions (Agendamentos)
ALTER TABLE public.psigestao_sessions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "sessions_admin_all" ON public.psigestao_sessions;
DROP POLICY IF EXISTS "sessions_select_lgpd" ON public.psigestao_sessions;
DROP POLICY IF EXISTS "sessions_write_admin" ON public.psigestao_sessions;
DROP POLICY IF EXISTS "sessions_insert_admin" ON public.psigestao_sessions;
DROP POLICY IF EXISTS "sessions_update_admin" ON public.psigestao_sessions;
DROP POLICY IF EXISTS "sessions_delete_admin" ON public.psigestao_sessions;

CREATE POLICY "sessions_select_lgpd" ON public.psigestao_sessions
  FOR SELECT USING (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
    OR patient_id::text = auth.uid()::text
  );

CREATE POLICY "sessions_insert_admin" ON public.psigestao_sessions
  FOR INSERT WITH CHECK (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  );

CREATE POLICY "sessions_update_admin" ON public.psigestao_sessions
  FOR UPDATE USING (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  )
  WITH CHECK (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  );

CREATE POLICY "sessions_delete_admin" ON public.psigestao_sessions
  FOR DELETE USING (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  );

-- 8) RLS Estrito em public.psigestao_tasks (Atividades)
ALTER TABLE public.psigestao_tasks ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "tasks_admin_all" ON public.psigestao_tasks;
DROP POLICY IF EXISTS "tasks_select_lgpd" ON public.psigestao_tasks;
DROP POLICY IF EXISTS "tasks_insert_admin" ON public.psigestao_tasks;
DROP POLICY IF EXISTS "tasks_update_lgpd" ON public.psigestao_tasks;
DROP POLICY IF EXISTS "tasks_delete_admin" ON public.psigestao_tasks;

CREATE POLICY "tasks_select_lgpd" ON public.psigestao_tasks
  FOR SELECT USING (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
    OR patient_id::text = auth.uid()::text
  );

CREATE POLICY "tasks_insert_admin" ON public.psigestao_tasks
  FOR INSERT WITH CHECK (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  );

CREATE POLICY "tasks_update_lgpd" ON public.psigestao_tasks
  FOR UPDATE USING (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
    OR patient_id::text = auth.uid()::text
  )
  WITH CHECK (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
    OR patient_id::text = auth.uid()::text
  );

CREATE POLICY "tasks_delete_admin" ON public.psigestao_tasks
  FOR DELETE USING (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  );

-- 9) RLS em public.psigestao_profile (leitura pública; edição SOMENTE Admin)
ALTER TABLE public.psigestao_profile ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Leitura publica do perfil" ON public.psigestao_profile;
DROP POLICY IF EXISTS "Admin pode atualizar perfil" ON public.psigestao_profile;
DROP POLICY IF EXISTS "profile_select_public" ON public.psigestao_profile;
DROP POLICY IF EXISTS "profile_write_admin" ON public.psigestao_profile;

CREATE POLICY "profile_select_public" ON public.psigestao_profile
  FOR SELECT USING (true);

CREATE POLICY "profile_write_admin" ON public.psigestao_profile
  FOR ALL USING (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  )
  WITH CHECK (
    lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  );

-- 10) Storage: bucket profile-photos (leitura pública; upload/edição SOMENTE Admin)
INSERT INTO storage.buckets (id, name, public)
VALUES ('profile-photos', 'profile-photos', true)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Leitura publica de fotos" ON storage.objects;
DROP POLICY IF EXISTS "Upload de fotos do perfil" ON storage.objects;
DROP POLICY IF EXISTS "Atualizacao de fotos do perfil" ON storage.objects;
DROP POLICY IF EXISTS "Exclusao de fotos do perfil" ON storage.objects;

CREATE POLICY "Leitura publica de fotos"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'profile-photos');

CREATE POLICY "Upload de fotos do perfil"
  ON storage.objects FOR INSERT
  WITH CHECK (
    bucket_id = 'profile-photos'
    AND lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  );

CREATE POLICY "Atualizacao de fotos do perfil"
  ON storage.objects FOR UPDATE
  USING (
    bucket_id = 'profile-photos'
    AND lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  );

CREATE POLICY "Exclusao de fotos do perfil"
  ON storage.objects FOR DELETE
  USING (
    bucket_id = 'profile-photos'
    AND lower(auth.jwt() ->> 'email') = 'admin@laryssasantos.psi.br'
  );

-- 11) Atualiza o cache do PostgREST
NOTIFY pgrst, 'reload schema';
