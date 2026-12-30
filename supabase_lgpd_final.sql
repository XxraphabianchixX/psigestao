-- =====================================================================
-- SQL FINAL BLINDADO (LGPD) — Portal PsiGestão
-- Admin exclusivo: admin@larissasantos.psi.br
-- =====================================================================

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

ALTER TABLE public.psigestao_users DROP COLUMN IF EXISTS password;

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
    (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br'
    OR id::text = auth.uid()::text
    OR email = (auth.jwt() ->> 'email')
  );

CREATE POLICY "users_insert_lgpd" ON public.psigestao_users
  FOR INSERT WITH CHECK ((auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br');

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

CREATE POLICY "users_delete_lgpd" ON public.psigestao_users
  FOR DELETE USING ((auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br');

ALTER TABLE public.psigestao_profile ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Leitura publica do perfil" ON public.psigestao_profile;
DROP POLICY IF EXISTS "Admin pode atualizar perfil" ON public.psigestao_profile;
DROP POLICY IF EXISTS "profile_select_public" ON public.psigestao_profile;
DROP POLICY IF EXISTS "profile_write_admin" ON public.psigestao_profile;

CREATE POLICY "profile_select_public" ON public.psigestao_profile FOR SELECT USING (true);
CREATE POLICY "profile_write_admin" ON public.psigestao_profile FOR ALL
  USING ((auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br')
  WITH CHECK ((auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br');

INSERT INTO storage.buckets (id, name, public)
VALUES ('profile-photos', 'profile-photos', true)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Leitura publica de fotos" ON storage.objects;
DROP POLICY IF EXISTS "Upload de fotos do perfil" ON storage.objects;
DROP POLICY IF EXISTS "Atualizacao de fotos do perfil" ON storage.objects;

CREATE POLICY "Leitura publica de fotos" ON storage.objects FOR SELECT USING (bucket_id = 'profile-photos');
CREATE POLICY "Upload de fotos do perfil" ON storage.objects FOR INSERT
  WITH CHECK (bucket_id = 'profile-photos' AND (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br');
CREATE POLICY "Atualizacao de fotos do perfil" ON storage.objects FOR UPDATE
  USING (bucket_id = 'profile-photos' AND (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br');
CREATE POLICY "Exclusao de fotos do perfil" ON storage.objects FOR DELETE
  USING (bucket_id = 'profile-photos' AND (auth.jwt() ->> 'email') = 'admin@larissasantos.psi.br');

NOTIFY pgrst, 'reload schema';
