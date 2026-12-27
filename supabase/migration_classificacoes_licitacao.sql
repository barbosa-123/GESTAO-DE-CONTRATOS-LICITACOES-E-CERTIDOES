-- Migracao: catalogos gerenciaveis de Tipos de Licitacao e Servicos de Alimentacao
-- Execute no SQL Editor do Supabase

-- Tipos de Licitacao
CREATE TABLE IF NOT EXISTS tipos_licitacao (
  id TEXT PRIMARY KEY,
  nome TEXT NOT NULL,
  active INTEGER NOT NULL DEFAULT 1,
  criado_em TEXT NOT NULL DEFAULT (now()::text)
);

INSERT INTO tipos_licitacao (id, nome, active, criado_em) VALUES
  ('tipo_lc_01', 'CONTRATO', 1, now()::text),
  ('tipo_lc_02', 'EDITAL', 1, now()::text),
  ('tipo_lc_03', 'PROCESSO', 1, now()::text)
ON CONFLICT (id) DO NOTHING;

-- Servicos de Alimentacao (objeto da licitacao)
CREATE TABLE IF NOT EXISTS objeto_servicos (
  id TEXT PRIMARY KEY,
  nome TEXT NOT NULL,
  active INTEGER NOT NULL DEFAULT 1,
  criado_em TEXT NOT NULL DEFAULT (now()::text)
);

INSERT INTO objeto_servicos (id, nome, active, criado_em) VALUES
  ('obj_01', 'Hospitalar', 1, now()::text),
  ('obj_02', 'merenda escolar', 1, now()::text),
  ('obj_03', 'industria', 1, now()::text)
ON CONFLICT (id) DO NOTHING;

-- Coluna tipo na tabela de licitacoes
ALTER TABLE licitacoes ADD COLUMN IF NOT EXISTS tipo TEXT DEFAULT '';
