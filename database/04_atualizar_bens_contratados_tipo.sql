<<<<<<< HEAD
=======
-- Atualização do módulo Bens Contratados: classificação opcional Tipo 1/2/3.
-- Seguro para execução repetida; não altera nem remove registros existentes.
>>>>>>> 07a2fd5d0bf484327d77235812b0a049bd4f01db
ALTER TABLE public.bens_contratados
    ADD COLUMN IF NOT EXISTS tipo_equipamento VARCHAR(20);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'bens_contratados_tipo_equipamento_ck'
    ) THEN
        ALTER TABLE public.bens_contratados
            ADD CONSTRAINT bens_contratados_tipo_equipamento_ck
<<<<<<< HEAD
            CHECK (
                tipo_equipamento IS NULL
                OR tipo_equipamento IN ('Tipo 1', 'Tipo 2', 'Tipo 3')
            );
=======
            CHECK (tipo_equipamento IS NULL OR tipo_equipamento IN ('Tipo 1', 'Tipo 2', 'Tipo 3'));
>>>>>>> 07a2fd5d0bf484327d77235812b0a049bd4f01db
    END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_bens_contratados_tipo
    ON public.bens_contratados (tipo_equipamento);
