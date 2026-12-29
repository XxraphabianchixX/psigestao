-- =====================================================================
-- SQL para ativar o "Meu Perfil" sincronizado com o index.html
-- Cole e execute no SQL Editor do seu projeto Supabase
-- =====================================================================

-- 1) Tabela para salvar foto e textos do perfil da psicóloga
CREATE TABLE IF NOT EXISTS public.psigestao_profile (
  id integer PRIMARY KEY DEFAULT 1,
  photo_url text,
  about text,
  history text,
  interest text,
  motivation text,
  updated_at timestamptz DEFAULT now()
);

-- Insere a linha inicial padrão (id = 1) caso não exista
INSERT INTO public.psigestao_profile (id, photo_url, about, history, interest, motivation)
VALUES (
  1,
  'larissa-foto.jpg',
  'Sou Larissa Santos, tenho 30 anos, sou Gestora de Recursos Humanos e atualmente pós-graduanda em Terapia Cognitivo-Comportamental (TCC).',
  'Meu interesse pela Psicologia está relacionado à curiosidade em compreender como pensamentos, emoções e experiências influenciam nossas escolhas e atitudes.',
  'A abordagem Cognitivo-Comportamental despertou minha atenção por trabalhar a relação entre pensamentos, sentimentos e comportamentos de forma prática e acolhedora.',
  'Acredito no cuidado humanizado como caminho para promover autonomia, equilíbrio emocional e qualidade de vida.'
)
ON CONFLICT (id) DO NOTHING;

-- Permissões de leitura pública (para o index.html ler sem login)
ALTER TABLE public.psigestao_profile ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Leitura publica do perfil" ON public.psigestao_profile;
CREATE POLICY "Leitura publica do perfil"
  ON public.psigestao_profile FOR SELECT
  USING (true);

DROP POLICY IF EXISTS "Admin pode atualizar perfil" ON public.psigestao_profile;
CREATE POLICY "Admin pode atualizar perfil"
  ON public.psigestao_profile FOR ALL
  USING (true)
  WITH CHECK (true);

-- 2) Bucket público no Storage para a foto de perfil
INSERT INTO storage.buckets (id, name, public)
VALUES ('profile-photos', 'profile-photos', true)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Leitura publica de fotos" ON storage.objects;
CREATE POLICY "Leitura publica de fotos"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'profile-photos');

DROP POLICY IF EXISTS "Upload de fotos do perfil" ON storage.objects;
CREATE POLICY "Upload de fotos do perfil"
  ON storage.objects FOR INSERT
  WITH CHECK (bucket_id = 'profile-photos');

DROP POLICY IF EXISTS "Atualizacao de fotos do perfil" ON storage.objects;
CREATE POLICY "Atualizacao de fotos do perfil"
  ON storage.objects FOR UPDATE
  USING (bucket_id = 'profile-photos');
