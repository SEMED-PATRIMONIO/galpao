-- Atualização aditiva e idempotente do Patrimônio SEMED.
-- Não remove nem altera dados/colunas existentes.

ALTER TABLE public.bens_contratados
    ADD COLUMN IF NOT EXISTS ativo boolean NOT NULL DEFAULT TRUE,
    ADD COLUMN IF NOT EXISTS inativado_em timestamp without time zone,
    ADD COLUMN IF NOT EXISTS inativado_por integer;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'bens_contratados_inativado_por_fkey'
          AND conrelid = 'public.bens_contratados'::regclass
    ) THEN
        ALTER TABLE public.bens_contratados
            ADD CONSTRAINT bens_contratados_inativado_por_fkey
            FOREIGN KEY (inativado_por) REFERENCES public.usuarios(id) ON DELETE SET NULL;
    END IF;
END $$;

ALTER TABLE public.chamados_computador
    ADD COLUMN IF NOT EXISTS modalidade_equipamento varchar(40),
    ADD COLUMN IF NOT EXISTS bem_contratado_id integer,
    ADD COLUMN IF NOT EXISTS equipamento_codigo varchar(100),
    ADD COLUMN IF NOT EXISTS equipamento_tipo varchar(20),
    ADD COLUMN IF NOT EXISTS equipamento_setor varchar(100);

ALTER TABLE public.chamados_impressora
    ADD COLUMN IF NOT EXISTS modalidade_equipamento varchar(40),
    ADD COLUMN IF NOT EXISTS bem_contratado_id integer,
    ADD COLUMN IF NOT EXISTS equipamento_codigo varchar(100),
    ADD COLUMN IF NOT EXISTS equipamento_tipo varchar(20),
    ADD COLUMN IF NOT EXISTS equipamento_setor varchar(100);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'chamados_computador_bem_contratado_id_fkey'
          AND conrelid = 'public.chamados_computador'::regclass
    ) THEN
        ALTER TABLE public.chamados_computador
            ADD CONSTRAINT chamados_computador_bem_contratado_id_fkey
            FOREIGN KEY (bem_contratado_id) REFERENCES public.bens_contratados(id) ON DELETE SET NULL;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'chamados_impressora_bem_contratado_id_fkey'
          AND conrelid = 'public.chamados_impressora'::regclass
    ) THEN
        ALTER TABLE public.chamados_impressora
            ADD CONSTRAINT chamados_impressora_bem_contratado_id_fkey
            FOREIGN KEY (bem_contratado_id) REFERENCES public.bens_contratados(id) ON DELETE SET NULL;
    END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_bens_contratados_local_ativo
    ON public.bens_contratados (local_id, ativo);


-- Histórico permanente de cada mudança de situação (inativação/reativação).
CREATE TABLE IF NOT EXISTS public.bens_contratados_historico_status (
    id bigserial PRIMARY KEY,
    bem_contratado_id integer NOT NULL
        REFERENCES public.bens_contratados(id) ON DELETE RESTRICT,
    ativo boolean NOT NULL,
    alterado_em timestamp without time zone NOT NULL DEFAULT NOW(),
    alterado_por integer REFERENCES public.usuarios(id) ON DELETE SET NULL
);

CREATE INDEX IF NOT EXISTS idx_bens_contratados_historico_bem_data
    ON public.bens_contratados_historico_status (bem_contratado_id, alterado_em DESC);
