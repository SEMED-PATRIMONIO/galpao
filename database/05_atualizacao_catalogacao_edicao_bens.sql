-- Atualização incremental do catálogo patrimonial.
-- Executar no banco estoque_central. Não remove nem recria tabelas/registros.
ALTER TABLE public.patrimonios
  ADD COLUMN IF NOT EXISTS patrimoniado boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS serial_numero varchar(150),
  ADD COLUMN IF NOT EXISTS propriedade_escola boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS propriedade_semed boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS observacao text;

-- Os campos antigos continuam preservados:
-- numero_serie = controle interno automático; patrimonio = Nº Patrimônio;
-- nota_fiscal = Marca/Modelo (novo uso na tela de catalogação).
