-- Execute no SQL Editor do Supabase para adicionar os novos campos da ficha de anamnese
ALTER TABLE psigestao_users
  ADD COLUMN IF NOT EXISTS profissao text,
  ADD COLUMN IF NOT EXISTS estado_civil text,
  ADD COLUMN IF NOT EXISTS contato_emergencia_nome text,
  ADD COLUMN IF NOT EXISTS contato_emergencia_telefone text;
