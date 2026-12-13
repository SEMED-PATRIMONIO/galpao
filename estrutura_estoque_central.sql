--
-- PostgreSQL database dump
--

\restrict vUIgZmJ2iZwwVrYLlQRFh5KT3dDXbIsvJQ1riODSGPatCZGReXpGJJ0apDk8TnK

-- Dumped from database version 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: perfil_enum; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.perfil_enum AS ENUM (
    'super',
    'admin',
    'escola',
    'estoque',
    'logistica',
    'dti',
    'impres',
    'humanos'
);


ALTER TYPE public.perfil_enum OWNER TO postgres;

--
-- Name: status_enum; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.status_enum AS ENUM (
    'ativo',
    'inativo'
);


ALTER TYPE public.status_enum OWNER TO postgres;

--
-- Name: status_patrimonio_enum; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.status_patrimonio_enum AS ENUM (
    'ESTOQUE',
    'ALOCADO'
);


ALTER TYPE public.status_patrimonio_enum OWNER TO postgres;

--
-- Name: status_pedido; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.status_pedido AS ENUM (
    'AGUARDANDO_AUTORIZACAO',
    'APROVADO',
    'SEPARACAO_INICIADA',
    'AGUARDANDO_COLETA',
    'EM_TRANSPORTE',
    'ENTREGUE',
    'RECUSADO',
    'DEVOLUCAO_PENDENTE',
    'DEVOLUCAO_AUTORIZADA',
    'DEVOLUCAO_EM_TRANSITO',
    'DEVOLVIDO',
    'COLETA_LIBERADA',
    'AGUARDANDO_SEPARACAO',
    'EM_SEPARACAO',
    'RECEBIDO'
);


ALTER TYPE public.status_pedido OWNER TO postgres;

--
-- Name: status_pedido_enum; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.status_pedido_enum AS ENUM (
    'AGUARDANDO APROVACAO',
    'PEDIDO AUTORIZADO',
    'EM SEPARACAO',
    'RETIRADA AUTORIZADA',
    'EM TRANSPORTE',
    'ENTREGUE',
    'RECUSADO'
);


ALTER TYPE public.status_pedido_enum OWNER TO postgres;

--
-- Name: tipo_enum; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.tipo_enum AS ENUM (
    'UNIFORMES',
    'PATRIMONIO',
    'MATERIAL'
);


ALTER TYPE public.tipo_enum OWNER TO postgres;

--
-- Name: tipo_historico_enum; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.tipo_historico_enum AS ENUM (
    'PRINCIPAL',
    'LOGISTICA'
);


ALTER TYPE public.tipo_historico_enum OWNER TO postgres;

--
-- Name: fn_criar_aluno_virtual_turma(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_criar_aluno_virtual_turma() RETURNS trigger
    LANGUAGE plpgsql
    AS $$ BEGIN INSERT INTO public.alunos (nome, turma_id, local_id, status) VALUES ('ENTREGA CONSOLIDADA - LOTE', NEW.id, NEW.local_id, 'ATIVO'); RETURN NEW; END; $$;


ALTER FUNCTION public.fn_criar_aluno_virtual_turma() OWNER TO postgres;

--
-- Name: fn_preencher_local_escola(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_preencher_local_escola() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Se o local_destino_id não foi informado, buscamos o local_id do usuário que criou o pedido
    IF NEW.local_destino_id IS NULL THEN
        SELECT local_id INTO NEW.local_destino_id 
        FROM usuarios 
        WHERE id = NEW.usuario_origem_id;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.fn_preencher_local_escola() OWNER TO postgres;

--
-- Name: func_sincronizar_estoque(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.func_sincronizar_estoque() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE produtos
    SET quantidade_estoque = (
        SELECT COALESCE(SUM(quantidade), 0)
        FROM estoque_tamanhos
        WHERE produto_id = COALESCE(NEW.produto_id, OLD.produto_id)
    )
    WHERE id = COALESCE(NEW.produto_id, OLD.produto_id);
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.func_sincronizar_estoque() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: alunos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.alunos (
    id integer NOT NULL,
    nome character varying(255) NOT NULL,
    matricula character varying(50),
    turma_id integer,
    local_id integer,
    status character varying(20) DEFAULT 'ATIVO'::character varying,
    data_cadastro timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.alunos OWNER TO postgres;

--
-- Name: alunos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.alunos_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.alunos_id_seq OWNER TO postgres;

--
-- Name: alunos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.alunos_id_seq OWNED BY public.alunos.id;


--
-- Name: bens_contratados; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.bens_contratados (
    id integer NOT NULL,
    codigo character varying(100) NOT NULL,
    produto character varying(20) NOT NULL,
    local_id integer NOT NULL,
    setor_id integer NOT NULL,
    ativo boolean DEFAULT true NOT NULL,
    inativado_em timestamp without time zone,
    inativado_por integer,
    tipo_equipamento character varying(20),
    CONSTRAINT bens_contratados_produto_check CHECK (((produto)::text = ANY ((ARRAY['CPU'::character varying, 'MONITOR'::character varying])::text[]))),
    CONSTRAINT bens_contratados_tipo_equipamento_ck CHECK (((tipo_equipamento IS NULL) OR ((tipo_equipamento)::text = ANY ((ARRAY['Tipo 1'::character varying, 'Tipo 2'::character varying, 'Tipo 3'::character varying])::text[]))))
);


ALTER TABLE public.bens_contratados OWNER TO postgres;

--
-- Name: bens_contratados_historico_status; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.bens_contratados_historico_status (
    id bigint NOT NULL,
    bem_contratado_id integer NOT NULL,
    ativo boolean NOT NULL,
    alterado_em timestamp without time zone DEFAULT now() NOT NULL,
    alterado_por integer
);


ALTER TABLE public.bens_contratados_historico_status OWNER TO postgres;

--
-- Name: bens_contratados_historico_status_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.bens_contratados_historico_status_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.bens_contratados_historico_status_id_seq OWNER TO postgres;

--
-- Name: bens_contratados_historico_status_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.bens_contratados_historico_status_id_seq OWNED BY public.bens_contratados_historico_status.id;


--
-- Name: bens_contratados_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.bens_contratados_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.bens_contratados_id_seq OWNER TO postgres;

--
-- Name: bens_contratados_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.bens_contratados_id_seq OWNED BY public.bens_contratados.id;


--
-- Name: categorias; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.categorias (
    id integer NOT NULL,
    nome character varying(100) NOT NULL
);


ALTER TABLE public.categorias OWNER TO postgres;

--
-- Name: categorias_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.categorias_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.categorias_id_seq OWNER TO postgres;

--
-- Name: categorias_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.categorias_id_seq OWNED BY public.categorias.id;


--
-- Name: chamados_computador; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.chamados_computador (
    id integer NOT NULL,
    local_id integer,
    usuario_origem_id integer,
    tipo_defeito character varying(100) NOT NULL,
    motivo text,
    status character varying(20) DEFAULT 'ABERTO'::character varying,
    data_abertura timestamp without time zone DEFAULT now(),
    data_fechamento timestamp without time zone,
    tecnico_id integer,
    observacoes_tecnicas text,
    modalidade_equipamento character varying(40),
    bem_contratado_id integer,
    equipamento_codigo character varying(100),
    equipamento_tipo character varying(20),
    equipamento_setor character varying(100)
);


ALTER TABLE public.chamados_computador OWNER TO postgres;

--
-- Name: chamados_computador_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.chamados_computador_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.chamados_computador_id_seq OWNER TO postgres;

--
-- Name: chamados_computador_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.chamados_computador_id_seq OWNED BY public.chamados_computador.id;


--
-- Name: chamados_impressora; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.chamados_impressora (
    id integer NOT NULL,
    impressora_id integer,
    tipo character varying(20) NOT NULL,
    status character varying(20) DEFAULT 'ABERTO'::character varying,
    motivo character varying(100),
    observacoes text,
    data_abertura timestamp without time zone DEFAULT now(),
    data_fechamento timestamp without time zone,
    tempo_decorrido interval,
    contador_encerramento integer,
    relatorio_tecnico text,
    tecnico_id integer,
    modalidade_equipamento character varying(40),
    bem_contratado_id integer,
    equipamento_codigo character varying(100),
    equipamento_tipo character varying(20),
    equipamento_setor character varying(100)
);


ALTER TABLE public.chamados_impressora OWNER TO postgres;

--
-- Name: chamados_impressora_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.chamados_impressora_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.chamados_impressora_id_seq OWNER TO postgres;

--
-- Name: chamados_impressora_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.chamados_impressora_id_seq OWNED BY public.chamados_impressora.id;


--
-- Name: documentos_fiscais; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.documentos_fiscais (
    id integer NOT NULL,
    tipo_doc character varying(20),
    numero_doc character varying(50),
    serie_doc character varying(10),
    chave_nfe character varying(50),
    data_entrada timestamp without time zone DEFAULT now(),
    usuario_id integer
);


ALTER TABLE public.documentos_fiscais OWNER TO postgres;

--
-- Name: documentos_fiscais_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.documentos_fiscais_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.documentos_fiscais_id_seq OWNER TO postgres;

--
-- Name: documentos_fiscais_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.documentos_fiscais_id_seq OWNED BY public.documentos_fiscais.id;


--
-- Name: entregas_alunos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.entregas_alunos (
    id integer NOT NULL,
    aluno_id integer,
    produto_id integer NOT NULL,
    tamanho character varying(20),
    quantidade integer DEFAULT 1 NOT NULL,
    data_entrega timestamp with time zone DEFAULT now() NOT NULL,
    usuario_id integer,
    local_id integer NOT NULL,
    observacao text,
    turma_id integer
);


ALTER TABLE public.entregas_alunos OWNER TO postgres;

--
-- Name: TABLE entregas_alunos; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON TABLE public.entregas_alunos IS 'Registra cada item de uniforme entregue a um aluno individualmente.';


--
-- Name: COLUMN entregas_alunos.aluno_id; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.entregas_alunos.aluno_id IS 'ID do aluno que recebeu o item.';


--
-- Name: COLUMN entregas_alunos.produto_id; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.entregas_alunos.produto_id IS 'ID do produto (uniforme) entregue.';


--
-- Name: COLUMN entregas_alunos.tamanho; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.entregas_alunos.tamanho IS 'Tamanho específico do produto entregue.';


--
-- Name: COLUMN entregas_alunos.data_entrega; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.entregas_alunos.data_entrega IS 'Data e hora exatas do registro da entrega.';


--
-- Name: COLUMN entregas_alunos.usuario_id; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.entregas_alunos.usuario_id IS 'ID do funcionário que registrou a entrega no sistema.';


--
-- Name: COLUMN entregas_alunos.local_id; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.entregas_alunos.local_id IS 'ID da escola onde a entrega foi realizada.';


--
-- Name: entregas_alunos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.entregas_alunos_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.entregas_alunos_id_seq OWNER TO postgres;

--
-- Name: entregas_alunos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.entregas_alunos_id_seq OWNED BY public.entregas_alunos.id;


--
-- Name: entregas_professores; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.entregas_professores (
    id integer NOT NULL,
    professor_id integer NOT NULL,
    produto_id integer NOT NULL,
    usuario_id integer NOT NULL,
    local_id integer NOT NULL,
    data_entrega timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.entregas_professores OWNER TO postgres;

--
-- Name: entregas_professores_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.entregas_professores_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.entregas_professores_id_seq OWNER TO postgres;

--
-- Name: entregas_professores_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.entregas_professores_id_seq OWNED BY public.entregas_professores.id;


--
-- Name: estoque; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.estoque (
    id integer NOT NULL,
    produto_id integer,
    tamanho character varying(20),
    quantidade integer DEFAULT 0,
    ultima_atualizacao timestamp without time zone DEFAULT now()
);


ALTER TABLE public.estoque OWNER TO postgres;

--
-- Name: estoque_grades; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.estoque_grades (
    id integer NOT NULL,
    produto_id integer NOT NULL,
    tamanho character varying(10) NOT NULL,
    quantidade integer DEFAULT 0
);


ALTER TABLE public.estoque_grades OWNER TO postgres;

--
-- Name: estoque_grades_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.estoque_grades_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.estoque_grades_id_seq OWNER TO postgres;

--
-- Name: estoque_grades_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.estoque_grades_id_seq OWNED BY public.estoque_grades.id;


--
-- Name: estoque_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.estoque_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.estoque_id_seq OWNER TO postgres;

--
-- Name: estoque_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.estoque_id_seq OWNED BY public.estoque.id;


--
-- Name: estoque_individual; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.estoque_individual (
    id integer NOT NULL,
    produto_id integer,
    local_id integer,
    numero_serie character varying(100) NOT NULL,
    status character varying(50) DEFAULT 'DISPONIVEL'::character varying,
    data_entrada timestamp without time zone DEFAULT now()
);


ALTER TABLE public.estoque_individual OWNER TO postgres;

--
-- Name: estoque_individual_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.estoque_individual_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.estoque_individual_id_seq OWNER TO postgres;

--
-- Name: estoque_individual_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.estoque_individual_id_seq OWNED BY public.estoque_individual.id;


--
-- Name: estoque_por_local; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.estoque_por_local (
    id integer NOT NULL,
    local_id integer NOT NULL,
    produto_id integer NOT NULL,
    tamanho character varying(20),
    quantidade integer DEFAULT 0 NOT NULL
);


ALTER TABLE public.estoque_por_local OWNER TO postgres;

--
-- Name: estoque_por_local_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.estoque_por_local_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.estoque_por_local_id_seq OWNER TO postgres;

--
-- Name: estoque_por_local_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.estoque_por_local_id_seq OWNED BY public.estoque_por_local.id;


--
-- Name: estoque_tamanhos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.estoque_tamanhos (
    id integer NOT NULL,
    produto_id integer,
    tamanho character varying(10),
    quantidade integer DEFAULT 0
);


ALTER TABLE public.estoque_tamanhos OWNER TO postgres;

--
-- Name: estoque_tamanhos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.estoque_tamanhos_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.estoque_tamanhos_id_seq OWNER TO postgres;

--
-- Name: estoque_tamanhos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.estoque_tamanhos_id_seq OWNED BY public.estoque_tamanhos.id;


--
-- Name: etapas_ensino; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.etapas_ensino (
    id integer NOT NULL,
    nome character varying(50) NOT NULL
);


ALTER TABLE public.etapas_ensino OWNER TO postgres;

--
-- Name: etapas_ensino_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.etapas_ensino_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.etapas_ensino_id_seq OWNER TO postgres;

--
-- Name: etapas_ensino_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.etapas_ensino_id_seq OWNED BY public.etapas_ensino.id;


--
-- Name: grade_horaria; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.grade_horaria (
    id integer NOT NULL,
    turma_id integer,
    professor_id integer,
    dia_semana integer,
    horario_inicio time without time zone,
    horario_fim time without time zone,
    disciplina character varying(100)
);


ALTER TABLE public.grade_horaria OWNER TO postgres;

--
-- Name: grade_horaria_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.grade_horaria_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.grade_horaria_id_seq OWNER TO postgres;

--
-- Name: grade_horaria_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.grade_horaria_id_seq OWNED BY public.grade_horaria.id;


--
-- Name: historico; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.historico (
    id integer NOT NULL,
    data timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    usuario_id integer,
    acao text NOT NULL,
    tipo_historico public.tipo_historico_enum DEFAULT 'PRINCIPAL'::public.tipo_historico_enum,
    quantidade_total integer DEFAULT 0,
    observacoes text,
    local_id integer,
    tipo character varying(10)
);


ALTER TABLE public.historico OWNER TO postgres;

--
-- Name: historico_detalhes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.historico_detalhes (
    id integer NOT NULL,
    historico_id integer,
    produto_id integer,
    tamanho character varying(10),
    quantidade integer,
    tipo_produto character varying(20)
);


ALTER TABLE public.historico_detalhes OWNER TO postgres;

--
-- Name: historico_detalhes_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.historico_detalhes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.historico_detalhes_id_seq OWNER TO postgres;

--
-- Name: historico_detalhes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.historico_detalhes_id_seq OWNED BY public.historico_detalhes.id;


--
-- Name: historico_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.historico_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.historico_id_seq OWNER TO postgres;

--
-- Name: historico_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.historico_id_seq OWNED BY public.historico.id;


--
-- Name: historico_log_pedidos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.historico_log_pedidos (
    id integer NOT NULL,
    data timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    pedido_id integer,
    usuario_id integer,
    status_anterior character varying(50),
    status_novo character varying(50),
    volumes integer,
    observacao text
);


ALTER TABLE public.historico_log_pedidos OWNER TO postgres;

--
-- Name: historico_log_pedidos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.historico_log_pedidos_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.historico_log_pedidos_id_seq OWNER TO postgres;

--
-- Name: historico_log_pedidos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.historico_log_pedidos_id_seq OWNED BY public.historico_log_pedidos.id;


--
-- Name: historico_movimentacoes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.historico_movimentacoes (
    id integer NOT NULL,
    data timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    usuario_id integer,
    produto_id integer,
    quantidade integer NOT NULL,
    tipo_movimentacao character varying(20),
    origem_destino text
);


ALTER TABLE public.historico_movimentacoes OWNER TO postgres;

--
-- Name: historico_movimentacoes_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.historico_movimentacoes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.historico_movimentacoes_id_seq OWNER TO postgres;

--
-- Name: historico_movimentacoes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.historico_movimentacoes_id_seq OWNED BY public.historico_movimentacoes.id;


--
-- Name: impressoras; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.impressoras (
    id integer NOT NULL,
    local_id integer,
    modelo character varying(50) NOT NULL,
    data_cadastro timestamp without time zone DEFAULT now()
);


ALTER TABLE public.impressoras OWNER TO postgres;

--
-- Name: impressoras_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.impressoras_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.impressoras_id_seq OWNER TO postgres;

--
-- Name: impressoras_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.impressoras_id_seq OWNED BY public.impressoras.id;


--
-- Name: ir_arquivos_split; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ir_arquivos_split (
    id integer NOT NULL,
    cpf_hash character varying(64) NOT NULL,
    nome_arquivo character varying(255) NOT NULL,
    data_geracao timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.ir_arquivos_split OWNER TO postgres;

--
-- Name: ir_arquivos_split_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.ir_arquivos_split_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.ir_arquivos_split_id_seq OWNER TO postgres;

--
-- Name: ir_arquivos_split_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.ir_arquivos_split_id_seq OWNED BY public.ir_arquivos_split.id;


--
-- Name: ir_auditoria_acessos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ir_auditoria_acessos (
    id integer NOT NULL,
    cpf_tentativa character varying(14),
    ip_origem character varying(100),
    data_hora timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    user_agent text,
    resultado character varying(20)
);


ALTER TABLE public.ir_auditoria_acessos OWNER TO postgres;

--
-- Name: ir_auditoria_acessos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.ir_auditoria_acessos_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.ir_auditoria_acessos_id_seq OWNER TO postgres;

--
-- Name: ir_auditoria_acessos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.ir_auditoria_acessos_id_seq OWNED BY public.ir_auditoria_acessos.id;


--
-- Name: ir_colaboradores_dados; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ir_colaboradores_dados (
    cpf character varying(14) NOT NULL,
    matricula character varying(20) NOT NULL
);


ALTER TABLE public.ir_colaboradores_dados OWNER TO postgres;

--
-- Name: itens_pedido; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.itens_pedido (
    id integer NOT NULL,
    pedido_id integer,
    produto_id integer,
    tamanho character varying(20),
    quantidade integer NOT NULL
);


ALTER TABLE public.itens_pedido OWNER TO postgres;

--
-- Name: itens_pedido_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.itens_pedido_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.itens_pedido_id_seq OWNER TO postgres;

--
-- Name: itens_pedido_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.itens_pedido_id_seq OWNED BY public.itens_pedido.id;


--
-- Name: locais; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.locais (
    id integer NOT NULL,
    nome character varying(100) NOT NULL,
    nome_oficial character varying(255),
    status character varying(20) DEFAULT 'ATIVO'::character varying
);


ALTER TABLE public.locais OWNER TO postgres;

--
-- Name: locais_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.locais_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.locais_id_seq OWNER TO postgres;

--
-- Name: locais_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.locais_id_seq OWNED BY public.locais.id;


--
-- Name: log_status_pedidos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.log_status_pedidos (
    id integer NOT NULL,
    pedido_id integer,
    usuario_id integer,
    status_anterior character varying(50),
    status_novo character varying(50),
    data_hora timestamp without time zone DEFAULT now(),
    observacao text
);


ALTER TABLE public.log_status_pedidos OWNER TO postgres;

--
-- Name: log_status_pedidos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.log_status_pedidos_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.log_status_pedidos_id_seq OWNER TO postgres;

--
-- Name: log_status_pedidos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.log_status_pedidos_id_seq OWNED BY public.log_status_pedidos.id;


--
-- Name: patrimonios; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.patrimonios (
    id integer NOT NULL,
    produto_id integer,
    numero_serie character varying(100),
    local_id integer,
    setor_id integer,
    status public.status_patrimonio_enum DEFAULT 'ESTOQUE'::public.status_patrimonio_enum,
    nota_fiscal character varying(50),
    pedido_id integer,
    data_atualizacao timestamp without time zone DEFAULT now(),
    documento_id integer,
    estado character varying(10) DEFAULT 'BOM'::character varying,
    adquirido_pos_2025 boolean DEFAULT false,
    url_nota_fiscal text,
    em_transito boolean DEFAULT false,
    local_destino_id integer,
    patrimonio character varying(100),
    CONSTRAINT patrimonios_estado_check CHECK (((estado)::text = ANY ((ARRAY['BOM'::character varying, 'RUIM'::character varying, 'PÉSSIMO'::character varying])::text[])))
);


ALTER TABLE public.patrimonios OWNER TO postgres;

--
-- Name: patrimonios_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.patrimonios_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.patrimonios_id_seq OWNER TO postgres;

--
-- Name: patrimonios_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.patrimonios_id_seq OWNED BY public.patrimonios.id;


--
-- Name: pedido_itens; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.pedido_itens (
    id integer NOT NULL,
    pedido_id integer,
    produto_id integer,
    quantidade_solicitada integer,
    quantidade_atendida integer DEFAULT 0,
    tamanho character varying(10),
    patrimonio_id integer,
    quantidade_total_enviada integer DEFAULT 0,
    quantidade integer,
    quantidade_entregue_total integer DEFAULT 0,
    quantidade_enviada_agora integer DEFAULT 0,
    quantidade_enviada integer DEFAULT 0
);


ALTER TABLE public.pedido_itens OWNER TO postgres;

--
-- Name: pedido_itens_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.pedido_itens_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.pedido_itens_id_seq OWNER TO postgres;

--
-- Name: pedido_itens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.pedido_itens_id_seq OWNED BY public.pedido_itens.id;


--
-- Name: pedido_remessa_itens; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.pedido_remessa_itens (
    id integer NOT NULL,
    remessa_id integer,
    produto_id integer,
    tamanho character varying(10),
    quantidade_enviada integer
);


ALTER TABLE public.pedido_remessa_itens OWNER TO postgres;

--
-- Name: pedido_remessa_itens_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.pedido_remessa_itens_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.pedido_remessa_itens_id_seq OWNER TO postgres;

--
-- Name: pedido_remessa_itens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.pedido_remessa_itens_id_seq OWNED BY public.pedido_remessa_itens.id;


--
-- Name: pedido_remessas; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.pedido_remessas (
    id integer NOT NULL,
    pedido_id integer,
    data_criacao timestamp without time zone DEFAULT now(),
    status character varying(50) DEFAULT 'EM SEPARAÇÃO'::character varying
);


ALTER TABLE public.pedido_remessas OWNER TO postgres;

--
-- Name: pedido_remessas_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.pedido_remessas_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.pedido_remessas_id_seq OWNER TO postgres;

--
-- Name: pedido_remessas_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.pedido_remessas_id_seq OWNED BY public.pedido_remessas.id;


--
-- Name: pedidos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.pedidos (
    id integer NOT NULL,
    usuario_origem_id integer,
    local_destino_id integer,
    data_criacao timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    status public.status_pedido DEFAULT 'AGUARDANDO_AUTORIZACAO'::public.status_pedido,
    motivo_recusa text,
    volumes integer DEFAULT 0,
    data_autorizacao timestamp without time zone,
    autorizado_por integer,
    usuario_separacao_id integer,
    data_separacao timestamp without time zone,
    data_saida timestamp without time zone,
    data_recebimento timestamp without time zone,
    tipo_pedido character varying(50),
    romaneio_id integer
);


ALTER TABLE public.pedidos OWNER TO postgres;

--
-- Name: pedidos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.pedidos_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.pedidos_id_seq OWNER TO postgres;

--
-- Name: pedidos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.pedidos_id_seq OWNED BY public.pedidos.id;


--
-- Name: produtos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.produtos (
    id integer NOT NULL,
    nome character varying(100) NOT NULL,
    tipo public.tipo_enum DEFAULT 'MATERIAL'::public.tipo_enum NOT NULL,
    categoria_id integer,
    quantidade_estoque integer DEFAULT 0,
    alerta_minimo integer DEFAULT 0,
    local_id integer NOT NULL
);


ALTER TABLE public.produtos OWNER TO postgres;

--
-- Name: produtos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.produtos_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.produtos_id_seq OWNER TO postgres;

--
-- Name: produtos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.produtos_id_seq OWNED BY public.produtos.id;


--
-- Name: professores; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.professores (
    id integer NOT NULL,
    nome character varying(255) NOT NULL,
    local_id integer,
    status character varying(20) DEFAULT 'ATIVO'::character varying,
    matric character varying(50),
    data_entrega_kit6 timestamp without time zone,
    local_entrega_kit6 integer
);


ALTER TABLE public.professores OWNER TO postgres;

--
-- Name: professores_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.professores_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.professores_id_seq OWNER TO postgres;

--
-- Name: professores_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.professores_id_seq OWNED BY public.professores.id;


--
-- Name: remessa_itens; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.remessa_itens (
    id integer NOT NULL,
    remessa_id integer,
    produto_id integer,
    tamanho character varying(10),
    quantidade_enviada integer
);


ALTER TABLE public.remessa_itens OWNER TO postgres;

--
-- Name: remessa_itens_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.remessa_itens_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.remessa_itens_id_seq OWNER TO postgres;

--
-- Name: remessa_itens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.remessa_itens_id_seq OWNED BY public.remessa_itens.id;


--
-- Name: remessas; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.remessas (
    id integer NOT NULL,
    pedido_id integer,
    usuario_id integer,
    data_saida timestamp without time zone DEFAULT now(),
    veiculo_info text
);


ALTER TABLE public.remessas OWNER TO postgres;

--
-- Name: remessas_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.remessas_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.remessas_id_seq OWNER TO postgres;

--
-- Name: remessas_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.remessas_id_seq OWNED BY public.remessas.id;


--
-- Name: romaneios; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.romaneios (
    id integer NOT NULL,
    usuario_estoque_id integer,
    motorista_nome character varying(255),
    veiculo_placa character varying(20),
    data_saida timestamp without time zone DEFAULT now(),
    status character varying(50) DEFAULT 'EM_TRANSPORTE'::character varying
);


ALTER TABLE public.romaneios OWNER TO postgres;

--
-- Name: romaneios_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.romaneios_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.romaneios_id_seq OWNER TO postgres;

--
-- Name: romaneios_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.romaneios_id_seq OWNED BY public.romaneios.id;


--
-- Name: setores; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.setores (
    id integer NOT NULL,
    nome character varying(100) NOT NULL,
    local_id integer
);


ALTER TABLE public.setores OWNER TO postgres;

--
-- Name: setores_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.setores_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.setores_id_seq OWNER TO postgres;

--
-- Name: setores_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.setores_id_seq OWNED BY public.setores.id;


--
-- Name: turmas; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.turmas (
    id integer NOT NULL,
    etapa_id integer,
    nome character varying(100) NOT NULL,
    local_id integer,
    ano_letivo integer DEFAULT 2026,
    qtd_alunos integer DEFAULT 0 NOT NULL,
    qtd_recebeu_material integer DEFAULT 0 NOT NULL,
    qtd_recebeu_uniforme integer DEFAULT 0 NOT NULL,
    data_entrega_material timestamp with time zone,
    data_entrega_uniforme timestamp with time zone,
    qtd_falta_material integer GENERATED ALWAYS AS ((qtd_alunos - qtd_recebeu_material)) STORED,
    qtd_falta_uniforme integer GENERATED ALWAYS AS ((qtd_alunos - qtd_recebeu_uniforme)) STORED
);


ALTER TABLE public.turmas OWNER TO postgres;

--
-- Name: turmas_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.turmas_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.turmas_id_seq OWNER TO postgres;

--
-- Name: turmas_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.turmas_id_seq OWNED BY public.turmas.id;


--
-- Name: usuarios; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.usuarios (
    id integer NOT NULL,
    nome character varying(100) NOT NULL,
    senha character varying(255) NOT NULL,
    perfil public.perfil_enum NOT NULL,
    local_id integer,
    status public.status_enum DEFAULT 'ativo'::public.status_enum
);


ALTER TABLE public.usuarios OWNER TO postgres;

--
-- Name: usuarios_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.usuarios_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.usuarios_id_seq OWNER TO postgres;

--
-- Name: usuarios_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.usuarios_id_seq OWNED BY public.usuarios.id;


--
-- Name: alunos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.alunos ALTER COLUMN id SET DEFAULT nextval('public.alunos_id_seq'::regclass);


--
-- Name: bens_contratados id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bens_contratados ALTER COLUMN id SET DEFAULT nextval('public.bens_contratados_id_seq'::regclass);


--
-- Name: bens_contratados_historico_status id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bens_contratados_historico_status ALTER COLUMN id SET DEFAULT nextval('public.bens_contratados_historico_status_id_seq'::regclass);


--
-- Name: categorias id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias ALTER COLUMN id SET DEFAULT nextval('public.categorias_id_seq'::regclass);


--
-- Name: chamados_computador id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chamados_computador ALTER COLUMN id SET DEFAULT nextval('public.chamados_computador_id_seq'::regclass);


--
-- Name: chamados_impressora id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chamados_impressora ALTER COLUMN id SET DEFAULT nextval('public.chamados_impressora_id_seq'::regclass);


--
-- Name: documentos_fiscais id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.documentos_fiscais ALTER COLUMN id SET DEFAULT nextval('public.documentos_fiscais_id_seq'::regclass);


--
-- Name: entregas_alunos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_alunos ALTER COLUMN id SET DEFAULT nextval('public.entregas_alunos_id_seq'::regclass);


--
-- Name: entregas_professores id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_professores ALTER COLUMN id SET DEFAULT nextval('public.entregas_professores_id_seq'::regclass);


--
-- Name: estoque id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque ALTER COLUMN id SET DEFAULT nextval('public.estoque_id_seq'::regclass);


--
-- Name: estoque_grades id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_grades ALTER COLUMN id SET DEFAULT nextval('public.estoque_grades_id_seq'::regclass);


--
-- Name: estoque_individual id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_individual ALTER COLUMN id SET DEFAULT nextval('public.estoque_individual_id_seq'::regclass);


--
-- Name: estoque_por_local id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_por_local ALTER COLUMN id SET DEFAULT nextval('public.estoque_por_local_id_seq'::regclass);


--
-- Name: estoque_tamanhos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_tamanhos ALTER COLUMN id SET DEFAULT nextval('public.estoque_tamanhos_id_seq'::regclass);


--
-- Name: etapas_ensino id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.etapas_ensino ALTER COLUMN id SET DEFAULT nextval('public.etapas_ensino_id_seq'::regclass);


--
-- Name: grade_horaria id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.grade_horaria ALTER COLUMN id SET DEFAULT nextval('public.grade_horaria_id_seq'::regclass);


--
-- Name: historico id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico ALTER COLUMN id SET DEFAULT nextval('public.historico_id_seq'::regclass);


--
-- Name: historico_detalhes id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico_detalhes ALTER COLUMN id SET DEFAULT nextval('public.historico_detalhes_id_seq'::regclass);


--
-- Name: historico_log_pedidos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico_log_pedidos ALTER COLUMN id SET DEFAULT nextval('public.historico_log_pedidos_id_seq'::regclass);


--
-- Name: historico_movimentacoes id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico_movimentacoes ALTER COLUMN id SET DEFAULT nextval('public.historico_movimentacoes_id_seq'::regclass);


--
-- Name: impressoras id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.impressoras ALTER COLUMN id SET DEFAULT nextval('public.impressoras_id_seq'::regclass);


--
-- Name: ir_arquivos_split id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ir_arquivos_split ALTER COLUMN id SET DEFAULT nextval('public.ir_arquivos_split_id_seq'::regclass);


--
-- Name: ir_auditoria_acessos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ir_auditoria_acessos ALTER COLUMN id SET DEFAULT nextval('public.ir_auditoria_acessos_id_seq'::regclass);


--
-- Name: itens_pedido id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.itens_pedido ALTER COLUMN id SET DEFAULT nextval('public.itens_pedido_id_seq'::regclass);


--
-- Name: locais id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.locais ALTER COLUMN id SET DEFAULT nextval('public.locais_id_seq'::regclass);


--
-- Name: log_status_pedidos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.log_status_pedidos ALTER COLUMN id SET DEFAULT nextval('public.log_status_pedidos_id_seq'::regclass);


--
-- Name: patrimonios id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.patrimonios ALTER COLUMN id SET DEFAULT nextval('public.patrimonios_id_seq'::regclass);


--
-- Name: pedido_itens id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_itens ALTER COLUMN id SET DEFAULT nextval('public.pedido_itens_id_seq'::regclass);


--
-- Name: pedido_remessa_itens id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_remessa_itens ALTER COLUMN id SET DEFAULT nextval('public.pedido_remessa_itens_id_seq'::regclass);


--
-- Name: pedido_remessas id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_remessas ALTER COLUMN id SET DEFAULT nextval('public.pedido_remessas_id_seq'::regclass);


--
-- Name: pedidos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos ALTER COLUMN id SET DEFAULT nextval('public.pedidos_id_seq'::regclass);


--
-- Name: produtos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos ALTER COLUMN id SET DEFAULT nextval('public.produtos_id_seq'::regclass);


--
-- Name: professores id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.professores ALTER COLUMN id SET DEFAULT nextval('public.professores_id_seq'::regclass);


--
-- Name: remessa_itens id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remessa_itens ALTER COLUMN id SET DEFAULT nextval('public.remessa_itens_id_seq'::regclass);


--
-- Name: remessas id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remessas ALTER COLUMN id SET DEFAULT nextval('public.remessas_id_seq'::regclass);


--
-- Name: romaneios id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.romaneios ALTER COLUMN id SET DEFAULT nextval('public.romaneios_id_seq'::regclass);


--
-- Name: setores id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.setores ALTER COLUMN id SET DEFAULT nextval('public.setores_id_seq'::regclass);


--
-- Name: turmas id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.turmas ALTER COLUMN id SET DEFAULT nextval('public.turmas_id_seq'::regclass);


--
-- Name: usuarios id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios ALTER COLUMN id SET DEFAULT nextval('public.usuarios_id_seq'::regclass);


--
-- Name: alunos alunos_matricula_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.alunos
    ADD CONSTRAINT alunos_matricula_key UNIQUE (matricula);


--
-- Name: alunos alunos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.alunos
    ADD CONSTRAINT alunos_pkey PRIMARY KEY (id);


--
-- Name: bens_contratados bens_contratados_codigo_uk; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bens_contratados
    ADD CONSTRAINT bens_contratados_codigo_uk UNIQUE (codigo);


--
-- Name: bens_contratados_historico_status bens_contratados_historico_status_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bens_contratados_historico_status
    ADD CONSTRAINT bens_contratados_historico_status_pkey PRIMARY KEY (id);


--
-- Name: bens_contratados bens_contratados_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bens_contratados
    ADD CONSTRAINT bens_contratados_pkey PRIMARY KEY (id);


--
-- Name: categorias categorias_nome_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias
    ADD CONSTRAINT categorias_nome_key UNIQUE (nome);


--
-- Name: categorias categorias_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias
    ADD CONSTRAINT categorias_pkey PRIMARY KEY (id);


--
-- Name: chamados_computador chamados_computador_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chamados_computador
    ADD CONSTRAINT chamados_computador_pkey PRIMARY KEY (id);


--
-- Name: chamados_impressora chamados_impressora_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chamados_impressora
    ADD CONSTRAINT chamados_impressora_pkey PRIMARY KEY (id);


--
-- Name: documentos_fiscais documentos_fiscais_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.documentos_fiscais
    ADD CONSTRAINT documentos_fiscais_pkey PRIMARY KEY (id);


--
-- Name: entregas_professores entrega_unica_professor; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_professores
    ADD CONSTRAINT entrega_unica_professor UNIQUE (professor_id, produto_id);


--
-- Name: entregas_alunos entregas_alunos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_alunos
    ADD CONSTRAINT entregas_alunos_pkey PRIMARY KEY (id);


--
-- Name: entregas_professores entregas_professores_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_professores
    ADD CONSTRAINT entregas_professores_pkey PRIMARY KEY (id);


--
-- Name: estoque_grades estoque_grades_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_grades
    ADD CONSTRAINT estoque_grades_pkey PRIMARY KEY (id);


--
-- Name: estoque_grades estoque_grades_produto_id_tamanho_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_grades
    ADD CONSTRAINT estoque_grades_produto_id_tamanho_key UNIQUE (produto_id, tamanho);


--
-- Name: estoque_individual estoque_individual_numero_serie_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_individual
    ADD CONSTRAINT estoque_individual_numero_serie_key UNIQUE (numero_serie);


--
-- Name: estoque_individual estoque_individual_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_individual
    ADD CONSTRAINT estoque_individual_pkey PRIMARY KEY (id);


--
-- Name: estoque estoque_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque
    ADD CONSTRAINT estoque_pkey PRIMARY KEY (id);


--
-- Name: estoque_por_local estoque_por_local_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_por_local
    ADD CONSTRAINT estoque_por_local_pkey PRIMARY KEY (id);


--
-- Name: estoque_tamanhos estoque_tamanhos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_tamanhos
    ADD CONSTRAINT estoque_tamanhos_pkey PRIMARY KEY (id);


--
-- Name: estoque_tamanhos estoque_tamanhos_produto_id_tamanho_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_tamanhos
    ADD CONSTRAINT estoque_tamanhos_produto_id_tamanho_key UNIQUE (produto_id, tamanho);


--
-- Name: etapas_ensino etapas_ensino_nome_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.etapas_ensino
    ADD CONSTRAINT etapas_ensino_nome_key UNIQUE (nome);


--
-- Name: etapas_ensino etapas_ensino_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.etapas_ensino
    ADD CONSTRAINT etapas_ensino_pkey PRIMARY KEY (id);


--
-- Name: grade_horaria grade_horaria_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.grade_horaria
    ADD CONSTRAINT grade_horaria_pkey PRIMARY KEY (id);


--
-- Name: historico_detalhes historico_detalhes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico_detalhes
    ADD CONSTRAINT historico_detalhes_pkey PRIMARY KEY (id);


--
-- Name: historico_log_pedidos historico_log_pedidos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico_log_pedidos
    ADD CONSTRAINT historico_log_pedidos_pkey PRIMARY KEY (id);


--
-- Name: historico_movimentacoes historico_movimentacoes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico_movimentacoes
    ADD CONSTRAINT historico_movimentacoes_pkey PRIMARY KEY (id);


--
-- Name: historico historico_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico
    ADD CONSTRAINT historico_pkey PRIMARY KEY (id);


--
-- Name: impressoras impressoras_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.impressoras
    ADD CONSTRAINT impressoras_pkey PRIMARY KEY (id);


--
-- Name: ir_arquivos_split ir_arquivos_split_cpf_hash_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ir_arquivos_split
    ADD CONSTRAINT ir_arquivos_split_cpf_hash_key UNIQUE (cpf_hash);


--
-- Name: ir_arquivos_split ir_arquivos_split_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ir_arquivos_split
    ADD CONSTRAINT ir_arquivos_split_pkey PRIMARY KEY (id);


--
-- Name: ir_auditoria_acessos ir_auditoria_acessos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ir_auditoria_acessos
    ADD CONSTRAINT ir_auditoria_acessos_pkey PRIMARY KEY (id);


--
-- Name: ir_colaboradores_dados ir_colaboradores_dados_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ir_colaboradores_dados
    ADD CONSTRAINT ir_colaboradores_dados_pkey PRIMARY KEY (cpf);


--
-- Name: itens_pedido itens_pedido_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.itens_pedido
    ADD CONSTRAINT itens_pedido_pkey PRIMARY KEY (id);


--
-- Name: locais locais_nome_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.locais
    ADD CONSTRAINT locais_nome_key UNIQUE (nome);


--
-- Name: locais locais_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.locais
    ADD CONSTRAINT locais_pkey PRIMARY KEY (id);


--
-- Name: log_status_pedidos log_status_pedidos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.log_status_pedidos
    ADD CONSTRAINT log_status_pedidos_pkey PRIMARY KEY (id);


--
-- Name: patrimonios patrimonios_numero_serie_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.patrimonios
    ADD CONSTRAINT patrimonios_numero_serie_key UNIQUE (numero_serie);


--
-- Name: patrimonios patrimonios_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.patrimonios
    ADD CONSTRAINT patrimonios_pkey PRIMARY KEY (id);


--
-- Name: pedido_itens pedido_itens_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_itens
    ADD CONSTRAINT pedido_itens_pkey PRIMARY KEY (id);


--
-- Name: pedido_remessa_itens pedido_remessa_itens_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_remessa_itens
    ADD CONSTRAINT pedido_remessa_itens_pkey PRIMARY KEY (id);


--
-- Name: pedido_remessas pedido_remessas_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_remessas
    ADD CONSTRAINT pedido_remessas_pkey PRIMARY KEY (id);


--
-- Name: pedidos pedidos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos
    ADD CONSTRAINT pedidos_pkey PRIMARY KEY (id);


--
-- Name: produtos produtos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos
    ADD CONSTRAINT produtos_pkey PRIMARY KEY (id);


--
-- Name: professores professores_matric_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.professores
    ADD CONSTRAINT professores_matric_key UNIQUE (matric);


--
-- Name: professores professores_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.professores
    ADD CONSTRAINT professores_pkey PRIMARY KEY (id);


--
-- Name: remessa_itens remessa_itens_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remessa_itens
    ADD CONSTRAINT remessa_itens_pkey PRIMARY KEY (id);


--
-- Name: remessas remessas_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remessas
    ADD CONSTRAINT remessas_pkey PRIMARY KEY (id);


--
-- Name: romaneios romaneios_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.romaneios
    ADD CONSTRAINT romaneios_pkey PRIMARY KEY (id);


--
-- Name: setores setores_nome_local_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.setores
    ADD CONSTRAINT setores_nome_local_unique UNIQUE (nome, local_id);


--
-- Name: setores setores_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.setores
    ADD CONSTRAINT setores_pkey PRIMARY KEY (id);


--
-- Name: turmas turma_unica_por_escola; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.turmas
    ADD CONSTRAINT turma_unica_por_escola UNIQUE (nome, local_id);


--
-- Name: turmas turmas_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.turmas
    ADD CONSTRAINT turmas_pkey PRIMARY KEY (id);


--
-- Name: estoque_por_local unique_estoque_local_produto_tamanho; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_por_local
    ADD CONSTRAINT unique_estoque_local_produto_tamanho UNIQUE (local_id, produto_id, tamanho);


--
-- Name: produtos unique_nome_local; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos
    ADD CONSTRAINT unique_nome_local UNIQUE (nome, local_id);


--
-- Name: patrimonios uq_numero_serie; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.patrimonios
    ADD CONSTRAINT uq_numero_serie UNIQUE (numero_serie);


--
-- Name: patrimonios uq_patrimonio_id; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.patrimonios
    ADD CONSTRAINT uq_patrimonio_id UNIQUE (patrimonio);


--
-- Name: usuarios usuarios_nome_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_nome_key UNIQUE (nome);


--
-- Name: usuarios usuarios_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_pkey PRIMARY KEY (id);


--
-- Name: entrega_unica_aluno_produto; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX entrega_unica_aluno_produto ON public.entregas_alunos USING btree (aluno_id, produto_id, COALESCE(tamanho, ''::character varying));


--
-- Name: idx_bens_contratados_historico_bem_data; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_bens_contratados_historico_bem_data ON public.bens_contratados_historico_status USING btree (bem_contratado_id, alterado_em DESC);


--
-- Name: idx_bens_contratados_local_ativo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_bens_contratados_local_ativo ON public.bens_contratados USING btree (local_id, ativo);


--
-- Name: idx_bens_contratados_local_setor; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_bens_contratados_local_setor ON public.bens_contratados USING btree (local_id, setor_id);


--
-- Name: idx_bens_contratados_tipo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_bens_contratados_tipo ON public.bens_contratados USING btree (tipo_equipamento);


--
-- Name: idx_chamados_pc_abertos; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_chamados_pc_abertos ON public.chamados_computador USING btree (status) WHERE ((status)::text = 'ABERTO'::text);


--
-- Name: idx_entregas_alunos_aluno_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_entregas_alunos_aluno_id ON public.entregas_alunos USING btree (aluno_id);


--
-- Name: idx_entregas_alunos_local_id_data; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_entregas_alunos_local_id_data ON public.entregas_alunos USING btree (local_id, data_entrega);


--
-- Name: idx_entregas_alunos_produto_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_entregas_alunos_produto_id ON public.entregas_alunos USING btree (produto_id);


--
-- Name: idx_entregas_prof_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_entregas_prof_id ON public.entregas_professores USING btree (professor_id);


--
-- Name: idx_estoque_local_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_estoque_local_id ON public.estoque_por_local USING btree (local_id);


--
-- Name: idx_estoque_produto_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_estoque_produto_id ON public.estoque_por_local USING btree (produto_id);


--
-- Name: idx_estoque_unico_local_item; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX idx_estoque_unico_local_item ON public.estoque_por_local USING btree (local_id, produto_id, COALESCE(tamanho, ''::character varying));


--
-- Name: idx_patrimonio_serie; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_patrimonio_serie ON public.patrimonios USING btree (numero_serie);


--
-- Name: idx_patrimonio_transito_destino; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_patrimonio_transito_destino ON public.patrimonios USING btree (local_destino_id) WHERE (em_transito = true);


--
-- Name: idx_produtos_local; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_produtos_local ON public.produtos USING btree (local_id);


--
-- Name: turmas tg_criar_aluno_virtual; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER tg_criar_aluno_virtual AFTER INSERT ON public.turmas FOR EACH ROW EXECUTE FUNCTION public.fn_criar_aluno_virtual_turma();


--
-- Name: pedidos trg_auto_local_destino; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_auto_local_destino BEFORE INSERT ON public.pedidos FOR EACH ROW EXECUTE FUNCTION public.fn_preencher_local_escola();


--
-- Name: estoque_tamanhos trg_sincronizar_estoque; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_sincronizar_estoque AFTER INSERT OR DELETE OR UPDATE ON public.estoque_tamanhos FOR EACH ROW EXECUTE FUNCTION public.func_sincronizar_estoque();


--
-- Name: alunos alunos_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.alunos
    ADD CONSTRAINT alunos_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: alunos alunos_turma_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.alunos
    ADD CONSTRAINT alunos_turma_id_fkey FOREIGN KEY (turma_id) REFERENCES public.turmas(id);


--
-- Name: bens_contratados_historico_status bens_contratados_historico_status_alterado_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bens_contratados_historico_status
    ADD CONSTRAINT bens_contratados_historico_status_alterado_por_fkey FOREIGN KEY (alterado_por) REFERENCES public.usuarios(id) ON DELETE SET NULL;


--
-- Name: bens_contratados_historico_status bens_contratados_historico_status_bem_contratado_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bens_contratados_historico_status
    ADD CONSTRAINT bens_contratados_historico_status_bem_contratado_id_fkey FOREIGN KEY (bem_contratado_id) REFERENCES public.bens_contratados(id) ON DELETE RESTRICT;


--
-- Name: bens_contratados bens_contratados_inativado_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bens_contratados
    ADD CONSTRAINT bens_contratados_inativado_por_fkey FOREIGN KEY (inativado_por) REFERENCES public.usuarios(id) ON DELETE SET NULL;


--
-- Name: bens_contratados bens_contratados_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bens_contratados
    ADD CONSTRAINT bens_contratados_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: bens_contratados bens_contratados_setor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bens_contratados
    ADD CONSTRAINT bens_contratados_setor_id_fkey FOREIGN KEY (setor_id) REFERENCES public.setores(id);


--
-- Name: chamados_computador chamados_computador_bem_contratado_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chamados_computador
    ADD CONSTRAINT chamados_computador_bem_contratado_id_fkey FOREIGN KEY (bem_contratado_id) REFERENCES public.bens_contratados(id) ON DELETE SET NULL;


--
-- Name: chamados_computador chamados_computador_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chamados_computador
    ADD CONSTRAINT chamados_computador_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: chamados_computador chamados_computador_tecnico_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chamados_computador
    ADD CONSTRAINT chamados_computador_tecnico_id_fkey FOREIGN KEY (tecnico_id) REFERENCES public.usuarios(id);


--
-- Name: chamados_computador chamados_computador_usuario_origem_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chamados_computador
    ADD CONSTRAINT chamados_computador_usuario_origem_id_fkey FOREIGN KEY (usuario_origem_id) REFERENCES public.usuarios(id);


--
-- Name: chamados_impressora chamados_impressora_bem_contratado_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chamados_impressora
    ADD CONSTRAINT chamados_impressora_bem_contratado_id_fkey FOREIGN KEY (bem_contratado_id) REFERENCES public.bens_contratados(id) ON DELETE SET NULL;


--
-- Name: chamados_impressora chamados_impressora_impressora_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chamados_impressora
    ADD CONSTRAINT chamados_impressora_impressora_id_fkey FOREIGN KEY (impressora_id) REFERENCES public.impressoras(id);


--
-- Name: chamados_impressora chamados_impressora_tecnico_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chamados_impressora
    ADD CONSTRAINT chamados_impressora_tecnico_fkey FOREIGN KEY (tecnico_id) REFERENCES public.usuarios(id);


--
-- Name: documentos_fiscais documentos_fiscais_usuario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.documentos_fiscais
    ADD CONSTRAINT documentos_fiscais_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id);


--
-- Name: entregas_alunos entregas_alunos_aluno_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_alunos
    ADD CONSTRAINT entregas_alunos_aluno_id_fkey FOREIGN KEY (aluno_id) REFERENCES public.alunos(id) ON DELETE RESTRICT;


--
-- Name: entregas_alunos entregas_alunos_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_alunos
    ADD CONSTRAINT entregas_alunos_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: entregas_alunos entregas_alunos_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_alunos
    ADD CONSTRAINT entregas_alunos_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id) ON DELETE RESTRICT;


--
-- Name: entregas_alunos entregas_alunos_turma_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_alunos
    ADD CONSTRAINT entregas_alunos_turma_id_fkey FOREIGN KEY (turma_id) REFERENCES public.turmas(id);


--
-- Name: entregas_alunos entregas_alunos_usuario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_alunos
    ADD CONSTRAINT entregas_alunos_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id);


--
-- Name: entregas_professores entregas_professores_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_professores
    ADD CONSTRAINT entregas_professores_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: entregas_professores entregas_professores_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_professores
    ADD CONSTRAINT entregas_professores_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id) ON DELETE RESTRICT;


--
-- Name: entregas_professores entregas_professores_professor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_professores
    ADD CONSTRAINT entregas_professores_professor_id_fkey FOREIGN KEY (professor_id) REFERENCES public.professores(id) ON DELETE RESTRICT;


--
-- Name: entregas_professores entregas_professores_usuario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_professores
    ADD CONSTRAINT entregas_professores_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id);


--
-- Name: estoque_grades estoque_grades_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_grades
    ADD CONSTRAINT estoque_grades_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- Name: estoque_individual estoque_individual_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_individual
    ADD CONSTRAINT estoque_individual_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: estoque_individual estoque_individual_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_individual
    ADD CONSTRAINT estoque_individual_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- Name: estoque_por_local estoque_por_local_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_por_local
    ADD CONSTRAINT estoque_por_local_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: estoque_por_local estoque_por_local_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_por_local
    ADD CONSTRAINT estoque_por_local_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- Name: estoque estoque_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque
    ADD CONSTRAINT estoque_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- Name: estoque_tamanhos estoque_tamanhos_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estoque_tamanhos
    ADD CONSTRAINT estoque_tamanhos_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- Name: historico fk_historico_local; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico
    ADD CONSTRAINT fk_historico_local FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: grade_horaria grade_horaria_professor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.grade_horaria
    ADD CONSTRAINT grade_horaria_professor_id_fkey FOREIGN KEY (professor_id) REFERENCES public.professores(id);


--
-- Name: grade_horaria grade_horaria_turma_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.grade_horaria
    ADD CONSTRAINT grade_horaria_turma_id_fkey FOREIGN KEY (turma_id) REFERENCES public.turmas(id) ON DELETE CASCADE;


--
-- Name: historico_detalhes historico_detalhes_historico_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico_detalhes
    ADD CONSTRAINT historico_detalhes_historico_id_fkey FOREIGN KEY (historico_id) REFERENCES public.historico(id) ON DELETE CASCADE;


--
-- Name: historico_detalhes historico_detalhes_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico_detalhes
    ADD CONSTRAINT historico_detalhes_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- Name: historico historico_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico
    ADD CONSTRAINT historico_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: historico_log_pedidos historico_log_pedidos_pedido_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico_log_pedidos
    ADD CONSTRAINT historico_log_pedidos_pedido_id_fkey FOREIGN KEY (pedido_id) REFERENCES public.pedidos(id);


--
-- Name: historico_log_pedidos historico_log_pedidos_usuario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico_log_pedidos
    ADD CONSTRAINT historico_log_pedidos_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id);


--
-- Name: historico_movimentacoes historico_movimentacoes_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico_movimentacoes
    ADD CONSTRAINT historico_movimentacoes_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- Name: historico_movimentacoes historico_movimentacoes_usuario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico_movimentacoes
    ADD CONSTRAINT historico_movimentacoes_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id);


--
-- Name: historico historico_usuario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.historico
    ADD CONSTRAINT historico_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id);


--
-- Name: impressoras impressoras_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.impressoras
    ADD CONSTRAINT impressoras_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: itens_pedido itens_pedido_pedido_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.itens_pedido
    ADD CONSTRAINT itens_pedido_pedido_id_fkey FOREIGN KEY (pedido_id) REFERENCES public.pedidos(id) ON DELETE CASCADE;


--
-- Name: itens_pedido itens_pedido_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.itens_pedido
    ADD CONSTRAINT itens_pedido_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- Name: log_status_pedidos log_status_pedidos_pedido_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.log_status_pedidos
    ADD CONSTRAINT log_status_pedidos_pedido_id_fkey FOREIGN KEY (pedido_id) REFERENCES public.pedidos(id) ON DELETE CASCADE;


--
-- Name: log_status_pedidos log_status_pedidos_usuario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.log_status_pedidos
    ADD CONSTRAINT log_status_pedidos_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id);


--
-- Name: patrimonios patrimonios_documento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.patrimonios
    ADD CONSTRAINT patrimonios_documento_id_fkey FOREIGN KEY (documento_id) REFERENCES public.documentos_fiscais(id);


--
-- Name: patrimonios patrimonios_local_destino_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.patrimonios
    ADD CONSTRAINT patrimonios_local_destino_id_fkey FOREIGN KEY (local_destino_id) REFERENCES public.locais(id);


--
-- Name: patrimonios patrimonios_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.patrimonios
    ADD CONSTRAINT patrimonios_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: patrimonios patrimonios_pedido_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.patrimonios
    ADD CONSTRAINT patrimonios_pedido_id_fkey FOREIGN KEY (pedido_id) REFERENCES public.pedidos(id);


--
-- Name: patrimonios patrimonios_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.patrimonios
    ADD CONSTRAINT patrimonios_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- Name: patrimonios patrimonios_setor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.patrimonios
    ADD CONSTRAINT patrimonios_setor_id_fkey FOREIGN KEY (setor_id) REFERENCES public.setores(id);


--
-- Name: pedido_itens pedido_itens_patrimonio_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_itens
    ADD CONSTRAINT pedido_itens_patrimonio_id_fkey FOREIGN KEY (patrimonio_id) REFERENCES public.patrimonios(id);


--
-- Name: pedido_itens pedido_itens_pedido_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_itens
    ADD CONSTRAINT pedido_itens_pedido_id_fkey FOREIGN KEY (pedido_id) REFERENCES public.pedidos(id);


--
-- Name: pedido_itens pedido_itens_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_itens
    ADD CONSTRAINT pedido_itens_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- Name: pedido_remessa_itens pedido_remessa_itens_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_remessa_itens
    ADD CONSTRAINT pedido_remessa_itens_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- Name: pedido_remessa_itens pedido_remessa_itens_remessa_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_remessa_itens
    ADD CONSTRAINT pedido_remessa_itens_remessa_id_fkey FOREIGN KEY (remessa_id) REFERENCES public.pedido_remessas(id) ON DELETE CASCADE;


--
-- Name: pedido_remessas pedido_remessas_pedido_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_remessas
    ADD CONSTRAINT pedido_remessas_pedido_id_fkey FOREIGN KEY (pedido_id) REFERENCES public.pedidos(id) ON DELETE CASCADE;


--
-- Name: pedidos pedidos_autorizado_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos
    ADD CONSTRAINT pedidos_autorizado_por_fkey FOREIGN KEY (autorizado_por) REFERENCES public.usuarios(id);


--
-- Name: pedidos pedidos_local_destino_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos
    ADD CONSTRAINT pedidos_local_destino_id_fkey FOREIGN KEY (local_destino_id) REFERENCES public.locais(id);


--
-- Name: pedidos pedidos_romaneio_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos
    ADD CONSTRAINT pedidos_romaneio_id_fkey FOREIGN KEY (romaneio_id) REFERENCES public.romaneios(id);


--
-- Name: pedidos pedidos_usuario_origem_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos
    ADD CONSTRAINT pedidos_usuario_origem_id_fkey FOREIGN KEY (usuario_origem_id) REFERENCES public.usuarios(id);


--
-- Name: pedidos pedidos_usuario_separacao_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos
    ADD CONSTRAINT pedidos_usuario_separacao_id_fkey FOREIGN KEY (usuario_separacao_id) REFERENCES public.usuarios(id);


--
-- Name: produtos produtos_categoria_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos
    ADD CONSTRAINT produtos_categoria_id_fkey FOREIGN KEY (categoria_id) REFERENCES public.categorias(id);


--
-- Name: produtos produtos_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos
    ADD CONSTRAINT produtos_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: professores professores_local_entrega_kit6_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.professores
    ADD CONSTRAINT professores_local_entrega_kit6_fkey FOREIGN KEY (local_entrega_kit6) REFERENCES public.locais(id);


--
-- Name: professores professores_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.professores
    ADD CONSTRAINT professores_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: remessa_itens remessa_itens_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remessa_itens
    ADD CONSTRAINT remessa_itens_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- Name: remessa_itens remessa_itens_remessa_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remessa_itens
    ADD CONSTRAINT remessa_itens_remessa_id_fkey FOREIGN KEY (remessa_id) REFERENCES public.remessas(id);


--
-- Name: remessas remessas_pedido_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remessas
    ADD CONSTRAINT remessas_pedido_id_fkey FOREIGN KEY (pedido_id) REFERENCES public.pedidos(id);


--
-- Name: remessas remessas_usuario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remessas
    ADD CONSTRAINT remessas_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id);


--
-- Name: romaneios romaneios_usuario_estoque_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.romaneios
    ADD CONSTRAINT romaneios_usuario_estoque_id_fkey FOREIGN KEY (usuario_estoque_id) REFERENCES public.usuarios(id);


--
-- Name: setores setores_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.setores
    ADD CONSTRAINT setores_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: turmas turmas_etapa_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.turmas
    ADD CONSTRAINT turmas_etapa_id_fkey FOREIGN KEY (etapa_id) REFERENCES public.etapas_ensino(id);


--
-- Name: turmas turmas_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.turmas
    ADD CONSTRAINT turmas_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- Name: usuarios usuarios_local_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_local_id_fkey FOREIGN KEY (local_id) REFERENCES public.locais(id);


--
-- PostgreSQL database dump complete
--

\unrestrict vUIgZmJ2iZwwVrYLlQRFh5KT3dDXbIsvJQ1riODSGPatCZGReXpGJJ0apDk8TnK

