-- Cadastro independente de bens contratados (não altera patrimonios/produtos).
CREATE TABLE IF NOT EXISTS public.bens_contratados (
    id SERIAL PRIMARY KEY,
    codigo VARCHAR(100) NOT NULL,
    produto VARCHAR(20) NOT NULL CHECK (produto IN ('CPU', 'MONITOR')),
    local_id INTEGER NOT NULL REFERENCES public.locais(id),
    setor_id INTEGER NOT NULL REFERENCES public.setores(id),
    CONSTRAINT bens_contratados_codigo_uk UNIQUE (codigo)
);
CREATE INDEX IF NOT EXISTS idx_bens_contratados_local_setor
    ON public.bens_contratados (local_id, setor_id);
