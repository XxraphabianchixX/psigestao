-- =====================================================================
-- SQL FINAL BLINDADO (LGPD) — Portal PsiGestão
-- Admin exclusivo: admin@larissasantos.psi.br
-- =====================================================================

-- 1) Novas colunas para Primeiro Acesso, Anamnese e Aceite LGPD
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

-- 2) Garante a coluna 'content' e libera 'summary' em public.psigestao_records (Prontuários)
CREATE TABLE IF NOT EXISTS public.psigestao_records (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  patient_id uuid REFERENCES public.psigestao_users(id) ON DELETE CASCADE,
  content text DEFAULT '',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE public.psigestao_records
  ADD COLUMN IF NOT EXISTS content text DEFAULT '';

ALTER TABLE public.psigestao_records
  ALTER COLUMN summary DROP NOT NULL,
  ALTER COLUMN summary SET DEFAULT '';

-- 3) Garante a coluna 'meet_link' em public.psigestao_sessions (Agendamentos)
ALTER TABLE public.psigestao_sessions
  ADD COLUMN IF NOT EXISTS meet_link text DEFAULT '';

-- 4) Garante as colunas 'due' e 'description' em public.psigestao_tasks (Atividades)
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

-- Leitura: Admin vê todos; Paciente vê SOMENTE a própria linha
CREATE POLICY "users_select_lgpd" ON public.psigestao_users
  FOR SELECT USING (
    (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br'
    OR id::text = auth.uid()::text
    OR email = (auth.jwt() ->> 'email')
  );

-- Inserção: Somente o Admin pode cadastrar pacientes
CREATE POLICY "users_insert_lgpd" ON public.psigestao_users
  FOR INSERT WITH CHECK (
    (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br'
  );

-- Atualização: Admin atualiza todos; Paciente atualiza SOMENTE a própria linha
CREATE POLICY "users_update_lgpd" ON public.psigestao_users
  FOR UPDATE USING (
    (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br'
    OR id::text = auth.uid()::text
    OR email = (auth.jwt() ->> 'email')
  )
  WITH CHECK (
    (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br'
    OR id::text = auth.uid()::text
    OR email = (auth.jwt() ->> 'email')
  );

-- Exclusão: Somente o Admin pode excluir
CREATE POLICY "users_delete_lgpd" ON public.psigestao_users
  FOR DELETE USING (
    (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br'
  );

-- 6) RLS Estrito em public.psigestao_records (Prontuários)
-- ATENÇÃO (Sigilo/LGPD): Somente o Admin pode ler, inserir, editar e excluir prontuários
ALTER TABLE public.psigestao_records ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "records_admin_all" ON public.psigestao_records;
DROP POLICY IF EXISTS "records_select_admin" ON public.psigestao_records;
DROP POLICY IF EXISTS "records_insert_admin" ON public.psigestao_records;
DROP POLICY IF EXISTS "records_update_admin" ON public.psigestao_records;
DROP POLICY IF EXISTS "records_delete_admin" ON public.psigestao_records;

CREATE POLICY "records_admin_all" ON public.psigestao_records
  FOR ALL USING (
    (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br'
  )
  WITH CHECK (
    (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br'
  );

-- 7) RLS em public.psigestao_profile (leitura pública para index/paciente; edição só Admin)
ALTER TABLE public.psigestao_profile ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Leitura publica do perfil" ON public.psigestao_profile;
DROP POLICY IF EXISTS "Admin pode atualizar perfil" ON public.psigestao_profile;
DROP POLICY IF EXISTS "profile_select_public" ON public.psigestao_profile;
DROP POLICY IF EXISTS "profile_write_admin" ON public.psigestao_profile;

CREATE POLICY "profile_select_public" ON public.psigestao_profile
  FOR SELECT USING (true);

CREATE POLICY "profile_write_admin" ON public.psigestao_profile
  FOR ALL USING (
    (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br'
  )
  WITH CHECK (
    (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br'
  );

-- 8) Storage: bucket profile-photos (leitura pública; upload/edição SOMENTE Admin)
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
    AND (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br'
  );

CREATE POLICY "Atualizacao de fotos do perfil"
  ON storage.objects FOR UPDATE
  USING (
    bucket_id = 'profile-photos'
    AND (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br'
  );

CREATE POLICY "Exclusao de fotos do perfil"
  ON storage.objects FOR DELETE
  USING (
    bucket_id = 'profile-photos'
    AND (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br'
  );

-- 9) Atualiza o cache do PostgREST
NOTIFY pgrst, 'reload schema';
