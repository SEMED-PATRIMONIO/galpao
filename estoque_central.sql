--
-- PostgreSQL database dump
--

\restrict ozifucEf3XE0iOvusBt2EZvYHQWJ2Af6rc75cp6GoIid2a4BJ1gVMAtc7aZOwf7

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
-- Data for Name: alunos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.alunos (id, nome, matricula, turma_id, local_id, status, data_cadastro) FROM stdin;
162	ENTREGA CONSOLIDADA - LOTE	\N	21	47	ATIVO	2026-06-26 16:50:21.910069
163	ENTREGA CONSOLIDADA - LOTE	\N	22	47	ATIVO	2026-07-03 14:40:20.877967
\.


--
-- Data for Name: bens_contratados; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.bens_contratados (id, codigo, produto, local_id, setor_id, ativo, inativado_em, inativado_por, tipo_equipamento) FROM stdin;
1	120382	CPU	39	16	t	\N	\N	\N
2	108327	MONITOR	39	16	t	\N	\N	\N
3	119316	CPU	39	17	t	\N	\N	\N
4	108003	MONITOR	39	17	t	\N	\N	\N
5	118931	CPU	53	18	t	\N	\N	\N
6	121477	MONITOR	53	18	t	\N	\N	\N
7	112703	CPU	53	19	t	\N	\N	\N
8	108091	MONITOR	53	19	t	\N	\N	\N
9	111565	CPU	53	20	t	\N	\N	\N
10	110559	CPU	53	21	t	\N	\N	\N
11	107397	MONITOR	53	21	t	\N	\N	\N
12	107625	CPU	1	23	t	\N	\N	\N
13	108711	MONITOR	1	23	t	\N	\N	\N
14	120919	CPU	1	22	t	\N	\N	\N
15	101330	MONITOR	1	22	t	\N	\N	\N
16	108274	CPU	1	22	t	\N	\N	\N
17	121726	MONITOR	1	22	t	\N	\N	\N
18	118930	CPU	1	22	t	\N	\N	\N
19	107093	MONITOR	1	22	t	\N	\N	\N
20	107619	CPU	2	25	t	\N	\N	\N
21	87136	MONITOR	2	25	t	\N	\N	\N
22	107158	CPU	2	24	t	\N	\N	\N
23	112443	MONITOR	2	24	t	\N	\N	\N
24	107227	CPU	2	24	t	\N	\N	\N
25	115870	MONITOR	2	24	t	\N	\N	\N
26	119598	CPU	2	24	t	\N	\N	\N
27	109195	MONITOR	2	24	t	\N	\N	\N
28	119688	CPU	2	24	t	\N	\N	\N
29	121932	MONITOR	2	24	t	\N	\N	\N
30	107612	CPU	4	26	t	\N	\N	\N
31	118298	MONITOR	4	26	t	\N	\N	\N
32	108351	CPU	4	27	t	\N	\N	\N
33	107998	MONITOR	4	27	t	\N	\N	\N
34	112669	CPU	4	28	t	\N	\N	\N
35	109871	MONITOR	4	28	t	\N	\N	\N
36	118706	CPU	4	29	t	\N	\N	\N
37	109100	MONITOR	4	29	t	\N	\N	\N
38	108199	CPU	25	30	t	\N	\N	\N
39	109374	MONITOR	25	30	t	\N	\N	\N
40	120602	CPU	25	30	t	\N	\N	\N
41	121795	MONITOR	25	30	t	\N	\N	\N
42	121065	CPU	25	31	t	\N	\N	\N
43	109800	MONITOR	25	31	t	\N	\N	\N
44	110758	CPU	25	32	t	\N	\N	\N
45	122410	MONITOR	25	32	t	\N	\N	\N
46	118935	CPU	25	33	t	\N	\N	\N
47	109290	MONITOR	25	33	t	\N	\N	\N
48	121056	CPU	5	34	t	\N	\N	\N
49	108564	MONITOR	5	34	t	\N	\N	\N
50	121987	CPU	5	34	t	\N	\N	\N
51	112617	MONITOR	5	34	t	\N	\N	\N
52	121993	CPU	5	35	t	\N	\N	\N
53	108772	MONITOR	5	35	t	\N	\N	\N
54	120916	CPU	5	36	t	\N	\N	\N
55	112532	MONITOR	5	36	t	\N	\N	\N
56	110063	CPU	40	37	t	\N	\N	\N
57	120350	MONITOR	40	37	t	\N	\N	\N
58	119594	CPU	40	37	t	\N	\N	\N
59	119629	MONITOR	40	37	t	\N	\N	\N
60	121067	CPU	40	38	t	\N	\N	\N
61	119153	MONITOR	40	38	t	\N	\N	\N
62	119767	CPU	40	39	t	\N	\N	\N
63	119151	MONITOR	40	39	t	\N	\N	\N
64	121984	CPU	40	40	t	\N	\N	\N
65	120244	MONITOR	40	40	t	\N	\N	\N
66	120914	CPU	40	41	t	\N	\N	\N
67	119624	MONITOR	40	41	t	\N	\N	\N
68	121367	CPU	40	41	t	\N	\N	\N
69	119834	MONITOR	40	41	t	\N	\N	\N
70	121368	CPU	26	44	t	\N	\N	\N
71	106854	MONITOR	26	44	t	\N	\N	\N
72	107465	CPU	26	42	t	\N	\N	\N
73	106712	MONITOR	26	42	t	\N	\N	\N
74	121378	CPU	26	43	t	\N	\N	\N
75	111904	MONITOR	26	43	t	\N	\N	\N
76	111738	CPU	26	45	t	\N	\N	\N
77	112563	MONITOR	26	45	t	\N	\N	\N
78	119582	CPU	26	45	t	\N	\N	\N
79	112627	MONITOR	26	45	t	\N	\N	\N
80	120571	CPU	26	46	t	\N	\N	\N
81	112940	MONITOR	26	46	t	\N	\N	\N
82	119513	CPU	26	46	t	\N	\N	\N
83	115886	MONITOR	26	46	t	\N	\N	\N
84	107159	CPU	26	46	t	\N	\N	\N
85	108631	MONITOR	26	46	t	\N	\N	\N
86	121750	CPU	26	46	t	\N	\N	\N
87	112630	MONITOR	26	46	t	\N	\N	\N
88	112089	CPU	26	47	t	\N	\N	\N
89	120243	MONITOR	26	47	t	\N	\N	\N
90	119575	CPU	26	47	t	\N	\N	\N
91	111159	MONITOR	26	47	t	\N	\N	\N
92	119606	CPU	26	47	t	\N	\N	\N
93	106848	MONITOR	26	47	t	\N	\N	\N
94	119770	CPU	26	47	t	\N	\N	\N
95	108483	MONITOR	26	47	t	\N	\N	\N
96	119012	CPU	6	48	t	\N	\N	\N
97	122155	MONITOR	6	48	t	\N	\N	\N
98	120987	CPU	6	49	t	\N	\N	\N
99	115395	MONITOR	6	49	t	\N	\N	\N
100	119841	CPU	6	49	t	\N	\N	\N
101	107258	MONITOR	6	49	t	\N	\N	\N
102	111918	CPU	6	49	t	\N	\N	\N
103	121806	MONITOR	6	49	t	\N	\N	\N
104	115154	CPU	7	50	t	\N	\N	\N
105	108782	MONITOR	7	50	t	\N	\N	\N
106	120904	CPU	7	50	t	\N	\N	\N
107	108527	MONITOR	7	50	t	\N	\N	\N
108	119335	CPU	7	51	t	\N	\N	\N
109	106690	MONITOR	7	51	t	\N	\N	\N
110	107083	CPU	7	52	t	\N	\N	\N
111	108104	MONITOR	7	52	t	\N	\N	\N
112	106734	CPU	8	53	t	\N	\N	\N
113	108526	MONITOR	8	53	t	\N	\N	\N
114	122128	CPU	8	54	t	\N	\N	\N
115	117664	MONITOR	8	54	t	\N	\N	\N
116	108134	CPU	8	54	t	\N	\N	\N
117	106612	MONITOR	8	54	t	\N	\N	\N
118	107008	CPU	8	55	t	\N	\N	\N
119	114912	MONITOR	8	55	t	\N	\N	\N
120	107303	CPU	9	56	t	\N	\N	\N
121	108407	MONITOR	9	56	t	\N	\N	\N
122	107141	CPU	9	57	t	\N	\N	\N
123	109752	MONITOR	9	57	t	\N	\N	\N
124	119616	CPU	9	58	t	\N	\N	\N
125	108908	MONITOR	9	58	t	\N	\N	\N
126	122352	CPU	9	58	t	\N	\N	\N
127	106742	MONITOR	9	58	t	\N	\N	\N
128	112687	CPU	10	59	t	\N	\N	\N
129	107999	MONITOR	10	59	t	\N	\N	\N
130	120501	CPU	10	59	t	\N	\N	\N
131	107116	MONITOR	10	59	t	\N	\N	\N
132	118933	CPU	10	60	t	\N	\N	\N
133	110595	MONITOR	10	60	t	\N	\N	\N
134	120989	CPU	10	61	t	\N	\N	\N
135	108691	MONITOR	10	61	t	\N	\N	\N
136	108064	CPU	11	62	t	\N	\N	\N
137	121794	MONITOR	11	62	t	\N	\N	\N
138	107615	CPU	11	63	t	\N	\N	\N
139	117773	MONITOR	11	63	t	\N	\N	\N
140	119589	CPU	11	63	t	\N	\N	\N
141	110532	MONITOR	11	63	t	\N	\N	\N
142	119778	CPU	11	64	t	\N	\N	\N
143	112912	MONITOR	11	64	t	\N	\N	\N
144	119086	CPU	12	65	t	\N	\N	\N
145	106678	MONITOR	12	65	t	\N	\N	\N
146	106718	CPU	12	65	t	\N	\N	\N
147	109108	MONITOR	12	65	t	\N	\N	\N
148	122135	CPU	12	66	t	\N	\N	\N
149	106917	MONITOR	12	66	t	\N	\N	\N
150	120488	CPU	12	67	t	\N	\N	\N
151	107207	MONITOR	12	67	t	\N	\N	\N
152	110064	CPU	12	67	t	\N	\N	\N
153	107662	MONITOR	12	67	t	\N	\N	\N
154	121413	CPU	13	69	t	\N	\N	\N
155	108760	MONITOR	13	69	t	\N	\N	\N
156	120911	CPU	13	68	t	\N	\N	\N
157	108666	MONITOR	13	68	t	\N	\N	\N
158	107065	CPU	13	68	t	\N	\N	\N
159	112860	MONITOR	13	68	t	\N	\N	\N
160	121575	CPU	13	70	t	\N	\N	\N
161	109012	MONITOR	13	70	t	\N	\N	\N
162	121428	CPU	14	71	t	\N	\N	\N
163	106623	MONITOR	14	71	t	\N	\N	\N
164	121920	CPU	14	71	t	\N	\N	\N
165	106823	MONITOR	14	71	t	\N	\N	\N
166	119613	CPU	14	72	t	\N	\N	\N
167	110502	MONITOR	14	72	t	\N	\N	\N
168	120927	CPU	14	72	t	\N	\N	\N
169	109209	MONITOR	14	72	t	\N	\N	\N
170	108205	CPU	14	73	t	\N	\N	\N
171	107992	MONITOR	14	73	t	\N	\N	\N
172	119486	CPU	15	74	t	\N	\N	\N
173	118283	MONITOR	15	74	t	\N	\N	\N
174	121001	CPU	15	74	t	\N	\N	\N
175	107866	MONITOR	15	74	t	\N	\N	\N
176	119514	CPU	15	75	t	\N	\N	\N
177	106757	MONITOR	15	75	t	\N	\N	\N
178	119571	CPU	15	75	t	\N	\N	\N
179	107139	MONITOR	15	75	t	\N	\N	\N
180	108361	CPU	16	76	t	\N	\N	\N
181	115993	MONITOR	16	76	t	\N	\N	\N
182	117807	CPU	16	77	t	\N	\N	\N
183	108624	MONITOR	16	77	t	\N	\N	\N
184	122136	CPU	16	77	t	\N	\N	\N
185	107872	MONITOR	16	77	t	\N	\N	\N
186	107461	CPU	16	77	t	\N	\N	\N
187	118311	MONITOR	16	77	t	\N	\N	\N
188	120912	CPU	16	77	t	\N	\N	\N
189	108066	MONITOR	16	77	t	\N	\N	\N
190	112672	CPU	16	77	t	\N	\N	\N
191	109757	MONITOR	16	77	t	\N	\N	\N
192	107012	CPU	18	78	t	\N	\N	\N
193	108696	MONITOR	18	78	t	\N	\N	\N
194	119590	CPU	18	79	t	\N	\N	\N
195	106597	MONITOR	18	79	t	\N	\N	\N
196	108340	CPU	18	80	t	\N	\N	\N
197	108694	MONITOR	18	80	t	\N	\N	\N
198	109615	CPU	18	81	t	\N	\N	\N
199	108411	MONITOR	18	81	t	\N	\N	\N
200	120599	CPU	17	82	t	\N	\N	\N
201	106677	MONITOR	17	82	t	\N	\N	\N
202	118183	CPU	17	83	t	\N	\N	\N
203	108374	MONITOR	17	83	t	\N	\N	\N
204	109783	CPU	17	84	t	\N	\N	\N
205	108779	MONITOR	17	84	t	\N	\N	\N
206	107222	CPU	17	85	t	\N	\N	\N
207	112116	MONITOR	17	85	t	\N	\N	\N
208	119592	CPU	19	15	t	\N	\N	\N
209	108912	MONITOR	19	15	t	\N	\N	\N
210	119769	CPU	19	14	t	\N	\N	\N
211	121820	MONITOR	19	14	t	\N	\N	\N
212	107086	CPU	19	86	t	\N	\N	\N
213	111481	MONITOR	19	86	t	\N	\N	\N
214	120608	CPU	19	86	t	\N	\N	\N
215	106595	MONITOR	19	86	t	\N	\N	\N
216	119401	CPU	20	87	t	\N	\N	\N
217	107528	MONITOR	20	87	t	\N	\N	\N
218	119490	CPU	20	88	t	\N	\N	\N
219	106849	MONITOR	20	88	t	\N	\N	\N
220	119579	CPU	20	89	t	\N	\N	\N
221	121698	MONITOR	20	89	t	\N	\N	\N
222	120905	CPU	20	89	t	\N	\N	\N
223	109345	MONITOR	20	89	t	\N	\N	\N
224	119772	CPU	21	133	t	\N	\N	\N
225	120643	MONITOR	21	133	t	\N	\N	\N
226	107140	CPU	21	90	t	\N	\N	\N
227	108409	MONITOR	21	90	t	\N	\N	\N
228	109050	CPU	21	91	t	\N	\N	\N
229	107458	MONITOR	21	91	t	\N	\N	\N
230	108131	CPU	21	92	t	\N	\N	\N
231	109070	MONITOR	21	92	t	\N	\N	\N
232	120913	CPU	21	92	t	\N	\N	\N
233	110524	MONITOR	21	92	t	\N	\N	\N
234	112502	CPU	22	93	t	\N	\N	\N
235	108455	MONITOR	22	93	t	\N	\N	\N
236	121424	CPU	22	94	t	\N	\N	\N
237	108296	MONITOR	22	94	t	\N	\N	\N
238	115826	CPU	22	94	t	\N	\N	\N
239	107102	MONITOR	22	94	t	\N	\N	\N
240	120496	CPU	22	95	t	\N	\N	\N
241	109192	MONITOR	22	95	t	\N	\N	\N
242	120908	CPU	22	95	t	\N	\N	\N
243	118658	MONITOR	22	95	t	\N	\N	\N
244	110735	CPU	22	95	t	\N	\N	\N
245	108014	MONITOR	22	95	t	\N	\N	\N
246	107972	CPU	24	96	t	\N	\N	\N
247	121380	MONITOR	24	96	t	\N	\N	\N
248	107701	CPU	24	97	t	\N	\N	\N
249	108740	MONITOR	24	97	t	\N	\N	\N
250	112705	CPU	24	98	t	\N	\N	\N
251	112624	MONITOR	24	98	t	\N	\N	\N
252	122069	CPU	24	98	t	\N	\N	\N
253	108773	MONITOR	24	98	t	\N	\N	\N
254	119763	CPU	27	99	t	\N	\N	\N
255	112329	MONITOR	27	99	t	\N	\N	\N
256	117392	CPU	27	100	t	\N	\N	\N
257	109075	MONITOR	27	100	t	\N	\N	\N
258	119583	CPU	27	101	t	\N	\N	\N
259	112659	MONITOR	27	101	t	\N	\N	\N
260	121059	CPU	27	101	t	\N	\N	\N
261	109760	MONITOR	27	101	t	\N	\N	\N
262	120610	CPU	27	101	t	\N	\N	\N
263	107395	MONITOR	27	101	t	\N	\N	\N
264	107226	CPU	27	101	t	\N	\N	\N
265	109812	MONITOR	27	101	t	\N	\N	\N
266	112606	CPU	28	102	t	\N	\N	\N
267	106629	MONITOR	28	102	t	\N	\N	\N
268	121134	CPU	28	102	t	\N	\N	\N
269	119803	MONITOR	28	102	t	\N	\N	\N
270	106722	CPU	28	104	t	\N	\N	\N
271	108741	MONITOR	28	104	t	\N	\N	\N
272	118175	CPU	28	105	t	\N	\N	\N
273	111477	MONITOR	28	105	t	\N	\N	\N
274	112808	CPU	28	105	t	\N	\N	\N
275	119117	MONITOR	28	105	t	\N	\N	\N
276	111642	CPU	28	106	t	\N	\N	\N
277	106675	MONITOR	28	106	t	\N	\N	\N
278	121222	CPU	29	107	t	\N	\N	\N
279	108780	MONITOR	29	107	t	\N	\N	\N
280	119584	CPU	29	107	t	\N	\N	\N
281	108406	MONITOR	29	107	t	\N	\N	\N
282	120590	CPU	29	108	t	\N	\N	\N
283	108218	MONITOR	29	108	t	\N	\N	\N
284	119687	CPU	29	108	t	\N	\N	\N
285	112640	MONITOR	29	108	t	\N	\N	\N
286	107459	CPU	23	110	t	\N	\N	\N
287	112126	MONITOR	23	110	t	\N	\N	\N
288	107607	CPU	23	110	t	\N	\N	\N
289	108517	MONITOR	23	110	t	\N	\N	\N
290	107002	CPU	23	111	t	\N	\N	\N
291	108590	MONITOR	23	111	t	\N	\N	\N
292	119175	CPU	23	111	t	\N	\N	\N
293	112642	MONITOR	23	111	t	\N	\N	\N
294	108265	CPU	30	112	t	\N	\N	\N
295	109212	MONITOR	30	112	t	\N	\N	\N
296	121295	CPU	30	112	t	\N	\N	\N
297	108330	MONITOR	30	112	t	\N	\N	\N
298	119848	CPU	30	113	t	\N	\N	\N
299	106632	MONITOR	30	113	t	\N	\N	\N
300	118705	CPU	30	113	t	\N	\N	\N
301	108170	MONITOR	30	113	t	\N	\N	\N
302	107230	CPU	31	114	t	\N	\N	\N
303	115981	MONITOR	31	114	t	\N	\N	\N
304	109785	CPU	31	115	t	\N	\N	\N
305	110599	MONITOR	31	115	t	\N	\N	\N
306	120606	CPU	31	116	t	\N	\N	\N
307	110512	MONITOR	31	116	t	\N	\N	\N
308	112066	CPU	31	117	t	\N	\N	\N
309	108303	MONITOR	31	117	t	\N	\N	\N
310	112177	CPU	31	117	t	\N	\N	\N
311	109384	MONITOR	31	117	t	\N	\N	\N
312	111546	CPU	31	117	t	\N	\N	\N
313	108538	MONITOR	31	117	t	\N	\N	\N
314	107290	CPU	32	118	t	\N	\N	\N
315	119527	MONITOR	32	118	t	\N	\N	\N
316	106867	CPU	32	118	t	\N	\N	\N
317	108637	MONITOR	32	118	t	\N	\N	\N
318	120672	CPU	32	119	t	\N	\N	\N
319	108523	MONITOR	32	119	t	\N	\N	\N
320	110060	CPU	32	119	t	\N	\N	\N
321	110870	MONITOR	32	119	t	\N	\N	\N
322	119781	CPU	32	119	t	\N	\N	\N
323	106603	MONITOR	32	119	t	\N	\N	\N
324	111209	CPU	32	120	t	\N	\N	\N
325	108442	MONITOR	32	120	t	\N	\N	\N
326	120373	CPU	32	120	t	\N	\N	\N
327	111375	MONITOR	32	120	t	\N	\N	\N
328	107470	CPU	33	121	t	\N	\N	\N
329	107997	MONITOR	33	121	t	\N	\N	\N
330	121366	CPU	33	122	t	\N	\N	\N
331	107421	MONITOR	33	122	t	\N	\N	\N
332	107479	CPU	33	123	t	\N	\N	\N
333	107417	MONITOR	33	123	t	\N	\N	\N
334	119404	CPU	33	123	t	\N	\N	\N
335	108558	MONITOR	33	123	t	\N	\N	\N
336	115730	CPU	33	124	t	\N	\N	\N
337	108778	MONITOR	33	124	t	\N	\N	\N
338	108045	CPU	33	125	t	\N	\N	\N
339	109346	MONITOR	33	125	t	\N	\N	\N
340	120200	CPU	33	125	t	\N	\N	\N
341	120437	MONITOR	33	125	t	\N	\N	\N
342	119482	CPU	33	125	t	\N	\N	\N
343	106766	MONITOR	33	125	t	\N	\N	\N
344	119591	CPU	34	126	t	\N	\N	\N
345	108000	MONITOR	34	126	t	\N	\N	\N
346	108206	CPU	34	127	t	\N	\N	\N
347	109200	MONITOR	34	127	t	\N	\N	\N
348	119710	CPU	34	127	t	\N	\N	\N
349	108304	MONITOR	34	127	t	\N	\N	\N
350	118953	CPU	34	128	t	\N	\N	\N
351	108555	MONITOR	34	128	t	\N	\N	\N
352	107613	CPU	35	129	t	\N	\N	\N
353	112841	MONITOR	35	129	t	\N	\N	\N
354	107157	CPU	35	130	t	\N	\N	\N
355	115996	MONITOR	35	130	t	\N	\N	\N
356	121988	CPU	35	130	t	\N	\N	\N
357	121859	MONITOR	35	130	t	\N	\N	\N
358	112414	CPU	35	131	t	\N	\N	\N
359	106705	MONITOR	35	131	t	\N	\N	\N
360	187546	CPU	58	134	t	\N	\N	\N
361	192293	MONITOR	58	134	t	\N	\N	\N
362	187525	CPU	58	134	t	\N	\N	\N
363	192311	MONITOR	58	134	t	\N	\N	\N
364	111173	CPU	43	135	t	\N	\N	\N
365	109911	MONITOR	43	135	t	\N	\N	\N
366	115172	CPU	43	135	t	\N	\N	\N
367	108677	MONITOR	43	135	t	\N	\N	\N
368	187512	CPU	59	136	t	\N	\N	\N
369	116835	MONITOR	59	136	t	\N	\N	\N
370	187534	CPU	59	136	t	\N	\N	\N
371	189250	MONITOR	59	136	t	\N	\N	\N
372	112210	CPU	59	136	t	\N	\N	\N
373	192297	MONITOR	59	136	t	\N	\N	\N
374	108124	CPU	59	136	t	\N	\N	\N
375	126102	MONITOR	59	136	t	\N	\N	\N
376	187514	CPU	60	137	t	\N	\N	\N
377	192296	MONITOR	60	137	t	\N	\N	\N
378	107296	CPU	41	138	t	\N	\N	\N
379	120240	MONITOR	41	138	t	\N	\N	\N
380	107610	CPU	41	138	t	\N	\N	\N
381	107862	MONITOR	41	138	t	\N	\N	\N
382	110138	CPU	41	138	t	\N	\N	\N
383	108160	MONITOR	41	138	t	\N	\N	\N
384	112510	CPU	41	138	t	\N	\N	\N
385	118762	MONITOR	41	138	t	\N	\N	\N
386	118595	CPU	41	138	t	\N	\N	\N
387	110525	MONITOR	41	138	t	\N	\N	\N
388	119197	CPU	41	138	t	\N	\N	\N
389	118996	MONITOR	41	138	t	\N	\N	\N
390	119782	CPU	41	138	t	\N	\N	\N
391	110501	MONITOR	41	138	t	\N	\N	\N
392	120199	CPU	41	138	t	\N	\N	\N
393	108216	MONITOR	41	138	t	\N	\N	\N
394	121772	CPU	41	138	t	\N	\N	\N
395	108373	MONITOR	41	138	t	\N	\N	\N
396	122132	CPU	41	138	t	\N	\N	\N
397	120622	MONITOR	41	138	t	\N	\N	\N
398	119585	CPU	45	139	t	\N	\N	\N
399	107904	MONITOR	45	139	t	\N	\N	\N
400	187524	CPU	45	139	t	\N	\N	\N
401	94210	MONITOR	45	139	t	\N	\N	\N
402	187555	CPU	45	139	t	\N	\N	\N
403	189245	MONITOR	45	139	t	\N	\N	\N
404	187522	CPU	45	139	t	\N	\N	\N
405	130118	MONITOR	45	139	t	\N	\N	\N
406	122061	CPU	45	139	t	\N	\N	\N
407	106762	MONITOR	45	139	t	\N	\N	\N
408	121480	CPU	45	139	t	\N	\N	\N
409	111591	MONITOR	45	139	t	\N	\N	\N
410	107148	CPU	45	139	t	\N	\N	\N
411	192298	MONITOR	45	139	t	\N	\N	\N
412	106716	CPU	45	139	t	\N	\N	\N
413	109676	MONITOR	45	139	t	\N	\N	\N
414	121904	CPU	45	139	t	\N	\N	\N
415	121805	MONITOR	45	139	t	\N	\N	\N
416	120923	CPU	45	139	t	\N	\N	\N
417	108871	MONITOR	45	139	t	\N	\N	\N
418	120921	CPU	45	139	t	\N	\N	\N
419	86539	MONITOR	45	139	t	\N	\N	\N
420	187538	CPU	54	140	t	\N	\N	\N
421	189248	MONITOR	54	140	t	\N	\N	\N
422	119765	CPU	54	140	t	\N	\N	\N
423	120999	CPU	54	140	t	\N	\N	\N
424	94172	MONITOR	54	140	t	\N	\N	\N
425	187533	CPU	54	140	t	\N	\N	\N
426	125982	MONITOR	54	140	t	\N	\N	\N
427	187583	CPU	54	140	t	\N	\N	\N
428	189249	MONITOR	54	140	t	\N	\N	\N
429	187513	CPU	54	140	t	\N	\N	\N
430	189247	MONITOR	54	140	t	\N	\N	\N
431	187535	CPU	54	140	t	\N	\N	\N
432	101392	MONITOR	54	140	t	\N	\N	\N
433	187551	CPU	54	140	t	\N	\N	\N
434	192292	MONITOR	54	140	t	\N	\N	\N
435	109552	CPU	38	141	t	\N	\N	\N
436	115791	MONITOR	38	141	t	\N	\N	\N
437	120390	CPU	38	141	t	\N	\N	\N
438	107180	MONITOR	38	141	t	\N	\N	\N
439	118949	CPU	38	141	t	\N	\N	\N
440	107354	MONITOR	38	141	t	\N	\N	\N
441	110925	CPU	38	141	t	\N	\N	\N
442	108707	MONITOR	38	141	t	\N	\N	\N
443	106805	CPU	55	142	t	\N	\N	\N
444	115893	MONITOR	55	142	t	\N	\N	\N
445	187544	CPU	42	143	t	\N	\N	\N
446	89523	MONITOR	42	143	t	\N	\N	\N
447	124649	MONITOR	42	143	t	\N	\N	\N
448	187523	CPU	42	143	t	\N	\N	\N
449	116347	MONITOR	42	143	t	\N	\N	\N
450	118905	CPU	42	143	t	\N	\N	\N
451	88713	MONITOR	42	143	t	\N	\N	\N
452	116853	MONITOR	42	143	t	\N	\N	\N
453	107238	CPU	44	144	t	\N	\N	\N
454	107399	MONITOR	44	144	t	\N	\N	\N
455	119708	CPU	44	144	t	\N	\N	\N
456	108320	MONITOR	44	144	t	\N	\N	\N
457	120605	CPU	44	144	t	\N	\N	\N
458	111901	MONITOR	44	144	t	\N	\N	\N
459	121985	CPU	44	144	t	\N	\N	\N
460	108329	MONITOR	44	144	t	\N	\N	\N
461	187557	CPU	44	144	t	\N	\N	\N
462	122048	MONITOR	44	144	t	\N	\N	\N
463	187594	CPU	44	144	t	\N	\N	\N
464	109464	MONITOR	44	144	t	\N	\N	\N
465	112310	CPU	41	138	t	\N	\N	\N
466	115860	MONITOR	41	138	t	\N	\N	\N
467	108135	CPU	41	138	t	\N	\N	\N
468	112662	MONITOR	41	138	t	\N	\N	\N
469	119400	CPU	41	138	t	\N	\N	\N
470	112437	MONITOR	41	138	t	\N	\N	\N
471	119167	CPU	41	138	t	\N	\N	\N
472	110908	MONITOR	41	138	t	\N	\N	\N
473	120504	CPU	36	145	t	\N	\N	\N
474	112541	MONITOR	36	145	t	\N	\N	\N
475	120573	CPU	36	145	t	\N	\N	\N
476	109269	MONITOR	36	145	t	\N	\N	\N
477	120600	CPU	36	145	t	\N	\N	\N
478	107874	MONITOR	36	145	t	\N	\N	\N
479	121483	CPU	36	145	t	\N	\N	\N
480	120614	MONITOR	36	145	t	\N	\N	\N
481	122127	CPU	36	145	t	\N	\N	\N
482	122108	MONITOR	36	145	t	\N	\N	\N
483	107011	CPU	56	146	t	\N	\N	\N
484	120072	MONITOR	56	146	t	\N	\N	\N
485	107162	CPU	56	146	t	\N	\N	\N
486	107886	MONITOR	56	146	t	\N	\N	\N
487	112296	CPU	56	146	t	\N	\N	\N
488	108029	MONITOR	56	146	t	\N	\N	\N
489	120395	CPU	56	146	t	\N	\N	\N
490	111240	MONITOR	56	146	t	\N	\N	\N
491	187521	CPU	46	147	t	\N	\N	\N
492	192301	MONITOR	46	147	t	\N	\N	\N
493	117804	CPU	46	147	t	\N	\N	\N
494	111061	MONITOR	46	147	t	\N	\N	\N
495	119628	MONITOR	46	147	t	\N	\N	\N
496	187584	CPU	47	148	t	\N	\N	\N
497	192290	MONITOR	47	148	t	\N	\N	\N
498	187547	CPU	47	148	t	\N	\N	\N
499	192305	MONITOR	47	148	t	\N	\N	\N
500	192915	CPU	47	148	t	\N	\N	\N
501	192307	MONITOR	47	148	t	\N	\N	\N
502	192919	CPU	47	148	t	\N	\N	\N
503	192295	MONITOR	47	148	t	\N	\N	\N
504	187554	CPU	47	148	t	\N	\N	\N
505	192310	MONITOR	47	148	t	\N	\N	\N
506	110400	CPU	57	149	t	\N	\N	\N
507	118991	MONITOR	57	149	t	\N	\N	\N
508	107534	CPU	57	149	t	\N	\N	\N
509	121940	MONITOR	57	149	t	\N	\N	\N
510	111920	CPU	37	132	t	\N	\N	\N
511	108386	MONITOR	37	132	t	\N	\N	\N
512	121054	CPU	37	132	t	\N	\N	\N
513	106600	MONITOR	37	132	t	\N	\N	\N
514	106725	CPU	37	132	t	\N	\N	\N
515	108764	MONITOR	37	132	t	\N	\N	\N
\.


--
-- Data for Name: bens_contratados_historico_status; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.bens_contratados_historico_status (id, bem_contratado_id, ativo, alterado_em, alterado_por) FROM stdin;
\.


--
-- Data for Name: categorias; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.categorias (id, nome) FROM stdin;
1	UNIFORMES
2	MATERIAL DIDATICO
4	MATERIAL LIMPEZA
5	MATERIAL PAPELARIA
7	FERRAMENTAS
6	PEDAGOGICO
\.


--
-- Data for Name: chamados_computador; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.chamados_computador (id, local_id, usuario_origem_id, tipo_defeito, motivo, status, data_abertura, data_fechamento, tecnico_id, observacoes_tecnicas, modalidade_equipamento, bem_contratado_id, equipamento_codigo, equipamento_tipo, equipamento_setor) FROM stdin;
168	4	20	Computador não liga	Desconectado	FECHADO	2026-09-28 09:17:55.991507	2026-09-29 10:40:28.191379	15		\N	\N	\N	\N	\N
169	12	49	Computador não liga		FECHADO	2026-09-28 10:34:31.912197	2026-10-02 11:18:46.002167	15		\N	\N	\N	\N	\N
15	25	40	Problemas de Internet / Rede	Internet não está funcionando 	FECHADO	2026-03-04 09:13:14.241653	2026-03-04 13:38:32.348854	15	Feito contato com a empresa e retornou com nomalização em 2 horas	\N	\N	\N	\N	\N
13	31	22	Outros	Preciso de ajuda com os tablets.\nO Wi-Fi não está conectando em nenhum Tablet.	FECHADO	2026-03-03 15:06:48.045435	2026-03-04 13:39:05.573012	15	Internet paga pelo PDDE fora do ar. Diretor entrou em contato com empresa.	\N	\N	\N	\N	\N
12	40	50	Computador não liga		FECHADO	2026-03-02 18:25:20.190127	2026-03-04 13:39:42.33004	15	Atendido no dia 03/02/26 Memoria ram com defeito.	\N	\N	\N	\N	\N
10	24	39	Erro de Software / Sistema	Manutenção dos Tablets!	FECHADO	2026-02-27 16:54:54.379917	2026-03-06 11:56:12.817129	15	Diretora ficou de organizar todos os tablets. Com isso fizemos um reparo no computador da secretaria, configuramos um roteador.	\N	\N	\N	\N	\N
11	29	44	Problemas de Internet / Rede	ESTAMOS SEM CONEXÃO COM A STREET NET.	FECHADO	2026-03-02 09:23:48.657301	2026-03-06 11:56:40.219844	15	Tecnico da empresa foi até a escola e reparou.	\N	\N	\N	\N	\N
16	28	43	Computador não liga	Estamos sem sinal de internet 	FECHADO	2026-03-05 09:15:48.419414	2026-03-06 11:57:51.85638	15	Fizemos os testes deixamos funcionando e configuramos a maquina da sala de orientação.	\N	\N	\N	\N	\N
17	25	40	Problemas de Internet / Rede	Internet parou de funcionar 	FECHADO	2026-03-05 10:25:44.401008	2026-03-06 11:58:12.049473	15	Tecnico foi até o local e configurou os equipamentos.	\N	\N	\N	\N	\N
20	25	40	Problemas de Internet / Rede	Não está funcionando 	FECHADO	2026-03-06 08:24:13.017149	2026-03-06 11:58:37.466933	15	Tecnico foi até o local e reparou os equipamentos.	\N	\N	\N	\N	\N
18	1	18	Computador não liga	A luz do PC fica piscando laranja e não liga.\nComputador da sala dos professores.	FECHADO	2026-03-05 11:19:01.29764	2026-03-09 08:13:50.179081	15	Atendemos a escola na sexta feira 06/03 e resolvemos o problema. 	\N	\N	\N	\N	\N
19	32	45	Outros	Telefone não funciona tem 1 semana. Fica com uma luz vermelha piscando.	FECHADO	2026-03-05 15:30:34.2852	2026-03-09 08:14:20.944303	15	Fizemos os testes junto a empresa e funciona perfeitamente.	\N	\N	\N	\N	\N
21	31	22	Problemas de Internet / Rede	Internet instável a todo momento. 	FECHADO	2026-03-06 14:38:43.754501	2026-03-09 08:15:10.29692	15	Entramos em contato com a empresa que verificou e solucionou o problema.	\N	\N	\N	\N	\N
22	31	22	Outros	Precisamos de conexão dos tablets com Wi-Fi. 	FECHADO	2026-03-06 14:39:24.092495	2026-03-09 08:17:02.360874	15	Indentificamos que a internet que a escola paga com o recurso do PDDE está instavel. Diretora ficou de ligar para o provedor.	\N	\N	\N	\N	\N
23	13	29	Problemas de Internet / Rede	Estamos sem internet desde sexta-feira, dia 06/03	FECHADO	2026-03-09 08:04:49.54575	2026-03-10 13:32:26.294275	15	Tecnico foi no local no mesmo dia e resolveu.	\N	\N	\N	\N	\N
26	21	37	Erro de Software / Sistema	O Word não está funcionando no computador da sala da orientação.	FECHADO	2026-03-09 12:30:22.094685	2026-03-10 13:32:57.546914	15	Estivemos na escola no dia 10/03 e resolvemos o problema.	\N	\N	\N	\N	\N
24	16	32	Computador não liga		FECHADO	2026-03-09 08:50:56.253506	2026-03-11 07:48:22.282244	15	RESOLVIDO DE IMEDIATO	\N	\N	\N	\N	\N
25	16	32	Problemas de Internet / Rede		FECHADO	2026-03-09 08:51:25.704567	2026-03-11 07:48:24.387338	15	RESOLVIDO DE IMEDIATO	\N	\N	\N	\N	\N
27	16	32	Problemas de Internet / Rede	Dede ontem que estamos sem internet.\nTem previsão de quando voltará a funcionar?	FECHADO	2026-03-10 09:00:11.729931	2026-03-11 07:48:27.987294	15	RESOLVIDO DE IMEDIATO	\N	\N	\N	\N	\N
28	16	32	Problemas de Internet / Rede		FECHADO	2026-03-10 12:01:15.291287	2026-03-11 07:48:30.978757	15	RESOLVIDO DE IMEDIATO	\N	\N	\N	\N	\N
29	25	40	Problemas de Internet / Rede	Sem sinal de Internet 	FECHADO	2026-03-10 12:30:02.049868	2026-03-11 07:48:36.227815	15	RESOLVIDO DE IMEDIATO	\N	\N	\N	\N	\N
30	34	47	Computador não liga		FECHADO	2026-03-11 08:15:23.260642	2026-03-13 10:19:10.402091	15	RESOLVIDO	\N	\N	\N	\N	\N
32	13	29	Outros	Telefone Sem Serviço 	FECHADO	2026-03-11 13:39:36.14194	2026-03-13 10:19:37.163938	15	PASSADO PARA A EMPRESA RESONSAVEL QUE RESOLVEU EM 24H	\N	\N	\N	\N	\N
33	17	34	Outros	Sem internet nas salas dos fundos 	FECHADO	2026-03-12 09:23:54.5095	2026-03-13 10:19:51.869461	15	TROCAMOS O ROTEADOR DA ESCOLA E RESOLVEMOS	\N	\N	\N	\N	\N
34	40	50	Problemas de Internet / Rede	A impressora não está configurada nos celulares e nem nos Tablets	FECHADO	2026-03-12 15:20:31.419834	2026-03-18 09:47:35.466649	15	Realizado sem mais detalhes.	\N	\N	\N	\N	\N
35	16	32	Computador não liga		FECHADO	2026-03-16 09:10:06.87779	2026-03-18 09:47:53.487428	15	Resolvido no mesmo dia da abertura de chamado.	\N	\N	\N	\N	\N
36	16	32	Problemas de Internet / Rede	Estamos sem internet 	FECHADO	2026-03-16 09:10:41.570223	2026-03-18 09:48:08.375779	15	Resolvido no mesmo dia.	\N	\N	\N	\N	\N
37	28	43	Outros	O notebook está desligando toda hora.	FECHADO	2026-03-16 11:10:29.097176	2026-03-18 09:49:07.451278	15	Retiramos o pc da escola e foi constatato vicio na bateria. Escola ficou de comprar a peça de reposição.	\N	\N	\N	\N	\N
38	7	25	Outros	Telefone não está funcionando . Está sem serviço 	FECHADO	2026-03-16 11:48:30.013034	2026-03-18 10:20:53.213897	15	Resolvido no mesmo dia 	\N	\N	\N	\N	\N
41	7	25	Problemas de Internet / Rede	Computador sem internet 	FECHADO	2026-03-17 11:43:51.507831	2026-03-18 10:21:04.696565	15	Resolvido no mesmo dia	\N	\N	\N	\N	\N
40	25	40	Problemas de Internet / Rede	Internet não está funcionando 	FECHADO	2026-03-17 10:47:45.047235	2026-03-18 10:21:28.968237	15	Resolvido no dia 18/03	\N	\N	\N	\N	\N
45	40	50	Problemas de Internet / Rede	Os computadores não estão conseguindo acessar a rede. 	FECHADO	2026-03-20 16:10:31.183481	2026-03-25 11:41:40.448459	15	Resolvido no dia seguinte a solicitação	\N	\N	\N	\N	\N
14	17	34	Outros	Instalar wi-fi e cabear	FECHADO	2026-03-03 18:09:13.933185	2026-04-06 13:19:37.980183	15	Realizado no dia de hoje 06/04/2026	\N	\N	\N	\N	\N
42	7	25	Outros	Colocar o Word no computador. 	FECHADO	2026-03-18 16:13:00.6707	2026-04-06 13:20:06.845252	15	Reazlizado no dia 02/04/2026	\N	\N	\N	\N	\N
47	40	50	Problemas de Internet / Rede	A internet não está funcionando. CEADQ 	FECHADO	2026-03-25 15:53:15.040379	2026-04-06 13:20:32.231546	15	Finalizado no dia 02/04/2026	\N	\N	\N	\N	\N
48	21	37	Computador não liga	Um dos computadores da secretaria está com a senha expirada e não liga.	FECHADO	2026-03-30 10:54:21.771161	2026-04-06 13:20:52.285386	15	Resolvido no dia 06/04/2026	\N	\N	\N	\N	\N
49	21	37	Computador não liga	Um dos computadores da secretaria está com a senha expirada e não liga.	FECHADO	2026-03-30 10:54:23.178945	2026-04-06 13:21:04.022823	15	Resolvido	\N	\N	\N	\N	\N
43	7	25	Outros	Configuração dos Tablets 	FECHADO	2026-03-19 15:31:34.169369	2026-05-13 09:19:57.309262	15		\N	\N	\N	\N	\N
44	16	32	Outros	A impressora esta mandando salvar o documento várias vezes antes de imprimir.\n	FECHADO	2026-03-20 09:04:43.723795	2026-05-13 09:20:01.399775	15		\N	\N	\N	\N	\N
46	4	20	Outros	Manutenção dos tablets. \nInstalar jogos pegagógicos 	FECHADO	2026-03-25 11:33:11.640184	2026-05-13 09:20:05.071834	15		\N	\N	\N	\N	\N
50	16	32	Outros	A impressora não está imprimindo.	FECHADO	2026-03-30 10:56:33.63633	2026-05-13 09:20:09.021735	15		\N	\N	\N	\N	\N
51	2	19	Outros	Solicito instalação de computadores	FECHADO	2026-03-31 10:05:31.760751	2026-05-13 09:20:15.085647	15		\N	\N	\N	\N	\N
52	29	44	Outros	Troca de senha do Roteador... já está espalhada pela escola inteira.	FECHADO	2026-04-06 09:44:30.730693	2026-05-13 09:20:22.039043	15		\N	\N	\N	\N	\N
54	35	48	Outros	Formatar tablet 	FECHADO	2026-04-09 11:11:48.174365	2026-05-13 09:20:29.406552	15		\N	\N	\N	\N	\N
55	25	40	Periféricos (Teclado/Mouse/Monitor)	Monitor das câmeras está ligando e desligando sozinho 	FECHADO	2026-04-10 09:05:03.801808	2026-05-13 09:20:32.95804	15		\N	\N	\N	\N	\N
31	11	28	Outros	Colocar ou seja cabeamento internet nos computadores trazidos pela Semed. Ja foi instalado do falta a Internet.	FECHADO	2026-03-11 11:08:23.867074	2026-05-13 09:21:16.806013	15		\N	\N	\N	\N	\N
70	28	43	Problemas de Internet / Rede	Estamos sem sinal de internet 	FECHADO	2026-05-06 08:32:47.321983	2026-05-20 09:17:11.729259	95	Chamado aberto OPA2026935477	\N	\N	\N	\N	\N
79	12	49	Problemas de Internet / Rede	Não está conectando	FECHADO	2026-05-20 14:20:02.042564	2026-05-20 15:00:39.662526	95	Chamado aberto OPA2026937153	\N	\N	\N	\N	\N
167	14	30	Computador não liga		FECHADO	2026-09-25 11:12:48.788173	2026-09-29 10:40:24.932937	15		\N	\N	\N	\N	\N
82	16	32	Computador não liga	Sem conexão com a internet 	FECHADO	2026-05-21 12:10:01.525414	2026-05-22 11:13:03.332006	95	o chamado foi aberto! OPA2026941323	\N	\N	\N	\N	\N
72	1	18	Outros	atela do compultador está com problemas de configuração e tremendo com se fosse apagar.	FECHADO	2026-05-06 12:37:47.385356	2026-05-22 16:20:44.034826	15	Realizamos a troca do monitor	\N	\N	\N	\N	\N
81	16	32	Computador não liga		FECHADO	2026-05-21 12:09:28.231214	2026-05-22 16:20:58.964092	15		\N	\N	\N	\N	\N
83	6	24	Outros	Manutenção em 3 computadores, mudança de sistema de Linux para windows também.	FECHADO	2026-05-21 15:35:46.569167	2026-05-22 16:21:21.290952	15	Computadores retirados para analise e reparo.	\N	\N	\N	\N	\N
58	10	27	Erro de Software / Sistema	Mensagem informando que o programa parou de funcionar corretamente, todos da Microsoft.	FECHADO	2026-04-17 10:37:50.589396	2026-04-27 15:37:01.162007	76	reset de senha em 3 micros. Office ok nos 4 micros.	\N	\N	\N	\N	\N
63	35	48	Problemas de Internet / Rede	Unidade sem internet 	FECHADO	2026-04-22 08:14:18.313022	2026-04-27 15:39:02.776552	76	Atendente Goulart acionou técnico para o local	\N	\N	\N	\N	\N
64	35	48	Problemas de Internet / Rede	Não tem internet na unidade escolar 	FECHADO	2026-04-27 08:08:31.155241	2026-04-27 15:39:17.723524	76	Resolvido.	\N	\N	\N	\N	\N
174	21	37	Outros	Troca de senhas da internet	ABERTO	2026-10-01 11:07:26.071321	\N	\N	\N	\N	\N	\N	\N	\N
87	17	34	Computador não liga	Impressora não imprime 	FECHADO	2026-06-02 13:58:16.45769	2026-06-08 16:14:32.384191	95		\N	\N	\N	\N	\N
86	17	34	Computador não liga	A impressora não está imprimindo	FECHADO	2026-06-02 13:54:39.322873	2026-06-08 16:14:38.489393	95		\N	\N	\N	\N	\N
39	35	48	Outros	Programar os tablets da unidade escolar	FECHADO	2026-03-17 08:55:45.991832	2026-05-13 09:19:53.402765	15		\N	\N	\N	\N	\N
53	13	29	Erro de Software / Sistema	Computador pedindo pra alterar a senha. De um, eu consegui, do outro não.	FECHADO	2026-04-07 15:52:29.969674	2026-05-13 09:20:26.559458	15		\N	\N	\N	\N	\N
56	25	40	Problemas de Internet / Rede	Internet não está funcionando 	FECHADO	2026-04-15 11:57:53.831678	2026-05-13 09:21:02.181878	15		\N	\N	\N	\N	\N
57	7	25	Outros	Compartimento da folha da impressora travando. 	FECHADO	2026-04-15 14:56:59.720704	2026-05-13 09:21:06.439357	15		\N	\N	\N	\N	\N
59	21	37	Outros	Instalação de roteador 	FECHADO	2026-04-17 11:54:40.36751	2026-05-13 09:21:09.245585	15		\N	\N	\N	\N	\N
60	21	37	Outros	Instalação de roteador 	FECHADO	2026-04-17 11:54:44.791075	2026-05-13 09:21:21.590201	15		\N	\N	\N	\N	\N
61	17	34	Computador não liga		FECHADO	2026-04-17 15:59:25.674815	2026-05-13 09:21:28.029193	15		\N	\N	\N	\N	\N
62	17	34	Computador não liga		FECHADO	2026-04-17 16:00:01.273267	2026-05-13 09:21:30.613969	15		\N	\N	\N	\N	\N
65	17	34	Outros	O computador não entra Internet. Já abri chamado antes do feriado. 	FECHADO	2026-04-28 07:28:15.443518	2026-05-13 09:21:35.678178	15		\N	\N	\N	\N	\N
66	25	40	Problemas de Internet / Rede	Sem sinal de Internet 	FECHADO	2026-04-29 09:32:10.712515	2026-05-13 09:21:40.727305	15		\N	\N	\N	\N	\N
67	16	32	Computador não liga		FECHADO	2026-04-30 07:49:12.931972	2026-05-13 09:21:47.928698	15		\N	\N	\N	\N	\N
68	16	32	Problemas de Internet / Rede		FECHADO	2026-04-30 07:49:33.856953	2026-05-13 09:21:51.007186	15		\N	\N	\N	\N	\N
71	20	36	Outros	Monitor de Computador novo com tela tremendo e com listras cinzas. 	FECHADO	2026-05-06 11:37:58.173848	2026-05-13 09:22:05.659991	15		\N	\N	\N	\N	\N
73	35	48	Computador não liga		FECHADO	2026-05-11 08:31:31.769707	2026-05-13 09:22:27.819368	15		\N	\N	\N	\N	\N
74	35	48	Outros	Tablet 	FECHADO	2026-05-11 08:31:47.418814	2026-05-13 09:22:33.870723	15		\N	\N	\N	\N	\N
75	25	40	Outros	Monitor de imagem das câmeras não está mostrando as imagens 	FECHADO	2026-05-11 10:08:00.990716	2026-05-13 09:22:41.294364	15		\N	\N	\N	\N	\N
76	6	24	Computador não liga	Não estamos conseguindo colocar ele para funcionar	FECHADO	2026-05-11 10:26:37.700625	2026-05-13 09:22:49.047697	15		\N	\N	\N	\N	\N
77	28	43	Problemas de Internet / Rede	A internet fica instantemente sem sinal 	FECHADO	2026-05-11 17:38:56.540632	2026-05-13 09:22:53.176048	15		\N	\N	\N	\N	\N
84	35	48	Computador não liga		FECHADO	2026-06-01 08:49:08.154739	2026-06-11 16:09:04.843421	15		\N	\N	\N	\N	\N
85	35	48	Outros	Configurar os tablets 	FECHADO	2026-06-01 08:49:28.296398	2026-06-11 16:09:10.111826	15		\N	\N	\N	\N	\N
89	24	39	Outros	Telefone não funciona	FECHADO	2026-06-08 12:32:34.005508	2026-06-11 16:09:14.877527	15		\N	\N	\N	\N	\N
95	40	50	Outros	Impressoras precisam ser conectadas na rede.	FECHADO	2026-06-10 23:17:27.333992	2026-06-11 16:09:44.672976	15		\N	\N	\N	\N	\N
94	24	39	Outros	Configurar as Câmera no celular que está off-line.	FECHADO	2026-06-10 10:26:15.534573	2026-06-11 16:09:49.78904	15		\N	\N	\N	\N	\N
92	17	34	Problemas de Internet / Rede	E a impressora não está reconhecendo o computador.	FECHADO	2026-06-09 08:22:23.448375	2026-06-11 16:10:58.839748	15		\N	\N	\N	\N	\N
78	24	39	Outros	Computador não imprime e impressora fica Off.	FECHADO	2026-05-18 10:57:01.493962	2026-06-11 16:11:23.884828	15		\N	\N	\N	\N	\N
96	5	23	Problemas de Internet / Rede	rede instavel e com intermitencia	FECHADO	2026-06-11 16:06:28.908957	2026-06-15 09:55:45.99961	95	O chamado já foi aberto diretamentecom a impresa! OPA2026986659	\N	\N	\N	\N	\N
98	28	43	Problemas de Internet / Rede	Internet sem sinal 	FECHADO	2026-06-15 11:40:49.387982	2026-06-17 12:17:05.425295	15		\N	\N	\N	\N	\N
99	17	34	Outros	Está travado a tela inicial	FECHADO	2026-06-16 09:42:30.144533	2026-06-17 12:17:10.762199	15		\N	\N	\N	\N	\N
102	17	34	Problemas de Internet / Rede		FECHADO	2026-06-17 09:42:31.976644	2026-06-17 12:17:14.65546	15		\N	\N	\N	\N	\N
101	17	34	Computador não liga	Não está funcionando. Pede senha nova. Mas reconhece	FECHADO	2026-06-17 09:40:21.493859	2026-06-17 12:17:17.64015	15		\N	\N	\N	\N	\N
91	29	44	Outros	INSTALAR O COMPUTADOR NA ORIENTAÇÃO	FECHADO	2026-06-08 15:47:14.695584	2026-06-17 12:18:47.328687	15		\N	\N	\N	\N	\N
90	32	45	Outros	Tela do monitor tremendo. Tela está distorcida.\nTem linha na tela	FECHADO	2026-06-08 14:40:29.863291	2026-06-17 12:18:54.849301	15		\N	\N	\N	\N	\N
103	18	33	Problemas de Internet / Rede	No final desta manhã,  um caminhão passou pela rua da escola e arrebentou o fio da Internet. 	FECHADO	2026-06-17 13:08:01.597407	2026-06-17 13:26:56.186452	15	Reportado a empresa	\N	\N	\N	\N	\N
88	29	44	Outros	instalação de computador na sala da orientação educacional	FECHADO	2026-06-03 14:23:21.675107	2026-06-17 13:27:14.333659	15		\N	\N	\N	\N	\N
97	32	45	Periféricos (Teclado/Mouse/Monitor)	A tecla “Ç” não está funcionando.	FECHADO	2026-06-12 14:18:39.02645	2026-06-17 15:47:41.039867	15	Fizemos a troca na unidade	\N	\N	\N	\N	\N
105	7	25	Problemas de Internet / Rede	Um computador não está com internet . 	FECHADO	2026-06-19 11:13:07.568084	2026-06-19 13:34:41.840572	95	Cabo com mal contato com a CPU	\N	\N	\N	\N	\N
104	28	43	Outros	Problema na impressora 	FECHADO	2026-06-18 14:40:05.771425	2026-06-19 13:35:12.529897	95	ONU trocada	\N	\N	\N	\N	\N
106	21	37	Outros	Bom dia, preciso de reorganização dos cabos da secretaria.	ABERTO	2026-06-23 08:52:53.845683	\N	\N	\N	\N	\N	\N	\N	\N
80	21	37	Problemas de Internet / Rede	A internet não está funcionando na sala da Etap	FECHADO	2026-05-21 08:10:27.350356	2026-06-23 15:40:54.400023	15	Resolvido	\N	\N	\N	\N	\N
93	21	37	Problemas de Internet / Rede	Instalação de cabo de internet para dois computadores.	FECHADO	2026-06-09 17:29:43.666062	2026-06-23 15:41:00.232476	15	Resolvido	\N	\N	\N	\N	\N
100	29	44	Outros	INSTALAÇÃO DE COMPUTADOR NA SALA DA ORIENTAÇÃO	FECHADO	2026-06-16 16:59:52.646763	2026-06-23 15:41:06.64241	15	Resolvido	\N	\N	\N	\N	\N
107	8	26	Problemas de Internet / Rede	Internet não está funcionando 	FECHADO	2026-06-23 09:43:53.318197	2026-06-23 15:41:19.852515	15	Resolvido	\N	\N	\N	\N	\N
109	24	39	Computador não liga	Computador da Secretaria não está imprimindo.	FECHADO	2026-06-30 14:00:51.303273	2026-07-07 08:12:15.031596	15		\N	\N	\N	\N	\N
110	24	39	Outros	Configuração de câmera	FECHADO	2026-06-30 14:01:14.405066	2026-07-07 08:12:18.168246	15		\N	\N	\N	\N	\N
165	31	22	Lentidão extrema / Travamento		FECHADO	2026-09-23 08:43:43.444403	2026-09-25 16:23:24.358884	15		\N	\N	\N	\N	\N
166	24	39	Problemas de Internet / Rede	Sem conexão de internet e sem linha telefônica.	FECHADO	2026-09-23 13:18:47.125322	2026-09-25 16:23:29.428679	15		\N	\N	\N	\N	\N
108	28	43	Problemas de Internet / Rede		FECHADO	2026-06-30 13:46:24.046309	2026-07-02 08:21:06.995584	95	O chamado foi aberto (OPA20261024705)	\N	\N	\N	\N	\N
69	26	41	Outros	Preciso da finalização das instalações referente a cabeamento e rede da nova unidade.	FECHADO	2026-05-03 23:48:41.111186	2026-07-03 08:55:08.061629	15		\N	\N	\N	\N	\N
115	6	24	Problemas de Internet / Rede	Não estamos conseguindo ter acesso a internet \n\n	FECHADO	2026-07-14 11:44:02.345824	2026-07-14 11:57:47.209221	95	Chamado aberto 20261053117.	\N	\N	\N	\N	\N
116	29	44	Outros	Instalar pacote Office nos novos computadores 	FECHADO	2026-07-16 14:03:22.16336	2026-07-20 10:59:27.802645	15		\N	\N	\N	\N	\N
113	52	104	Outros	Auxílio para utilização da impressora e câmera .	FECHADO	2026-07-06 15:39:09.627189	2026-07-27 13:22:31.302944	15		\N	\N	\N	\N	\N
112	31	22	Outros	Nosso telefone não está funcionando faz muito tempo.\nPrecisamos recuperar imagens das câmeras,  e manutenção no monitor as imagens não aparecem. 	FECHADO	2026-07-01 05:34:42.065721	2026-07-27 13:22:37.030625	15		\N	\N	\N	\N	\N
119	53	108	Computador não liga		FECHADO	2026-07-27 13:53:10.224744	2026-07-27 16:27:31.752846	15		\N	\N	\N	\N	\N
118	29	44	Problemas de Internet / Rede	REINSTALAR A INTERNET NA SECRETARIA	FECHADO	2026-07-20 10:51:25.281064	2026-07-27 16:27:35.560839	15		\N	\N	\N	\N	\N
117	29	44	Outros	INSTALAÇÃO DO PACOTE OFFICE 2026	FECHADO	2026-07-20 10:44:30.119805	2026-07-27 16:27:39.052829	15		\N	\N	\N	\N	\N
114	23	52	Problemas de Internet / Rede	Configurar a Internet no computador 	FECHADO	2026-07-09 11:39:29.049573	2026-08-03 16:47:32.37483	15		\N	\N	\N	\N	\N
121	35	48	Problemas de Internet / Rede		FECHADO	2026-08-04 09:33:31.831697	2026-08-04 09:39:55.954326	95	OPA20261111667	\N	\N	\N	\N	\N
124	16	32	Computador não liga		FECHADO	2026-08-05 08:05:32.127084	2026-08-06 13:09:11.071028	15		\N	\N	\N	\N	\N
123	7	25	Periféricos (Teclado/Mouse/Monitor)	Não há comunicação do cabinete com o monitor. Computador da escola. 	FECHADO	2026-08-05 07:50:43.498984	2026-08-06 14:27:11.823247	15		\N	\N	\N	\N	\N
126	25	40	Problemas de Internet / Rede	Internet não está funcionando 	FECHADO	2026-08-06 08:49:00.440943	2026-08-06 15:34:54.209451	95	OPA20261119859	\N	\N	\N	\N	\N
131	35	48	Problemas de Internet / Rede	Estamos sem internet e percebemos que depois das 10h tem sido recorrente.	FECHADO	2026-08-11 11:41:04.786548	2026-08-12 08:49:08.888033	95	OPA20261132151.	\N	\N	\N	\N	\N
122	1	18	Outros	Não está se comunicando com a impressora, solicito suporte. Desde já obrigada.	FECHADO	2026-08-04 14:14:54.969735	2026-08-13 15:27:17.963894	15		\N	\N	\N	\N	\N
127	40	50	Lentidão extrema / Travamento	Computadores estão lentos e outros não conseguem acessar página inicial	FECHADO	2026-08-06 15:59:21.257811	2026-08-13 15:27:25.444941	15		\N	\N	\N	\N	\N
128	13	29	Outros	Problemas com senha (não entra) e não consigo trocar.	FECHADO	2026-08-10 09:21:07.957564	2026-08-13 15:27:29.555031	15		\N	\N	\N	\N	\N
130	5	23	Computador não liga		FECHADO	2026-08-11 08:47:15.759926	2026-08-13 15:27:38.224226	15		\N	\N	\N	\N	\N
132	29	44	Problemas de Internet / Rede	Computador da secretaria foi desligado da internet, não conseguimos identificar o motivo.	FECHADO	2026-08-11 19:25:57.01696	2026-08-13 15:27:41.05926	15		\N	\N	\N	\N	\N
135	24	39	Erro de Software / Sistema	Problemas de comando impressão	FECHADO	2026-08-12 10:05:34.726024	2026-08-13 15:27:57.504978	15		\N	\N	\N	\N	\N
134	35	48	Computador não liga		FECHADO	2026-08-12 08:42:24.975646	2026-08-13 15:40:32.2965	15		\N	\N	\N	\N	\N
133	25	40	Erro de Software / Sistema	Pacote office não está abrindo 	FECHADO	2026-08-12 08:33:38.191936	2026-08-14 10:07:39.989065	15		\N	\N	\N	\N	\N
125	25	40	Periféricos (Teclado/Mouse/Monitor)	Cabo de Internet 	FECHADO	2026-08-05 08:31:57.231876	2026-08-14 10:07:46.33008	15		\N	\N	\N	\N	\N
120	25	40	Lentidão extrema / Travamento	Computador não está funcionando 	FECHADO	2026-08-04 09:12:16.900927	2026-08-14 10:07:51.074617	15		\N	\N	\N	\N	\N
129	52	104	Problemas de Internet / Rede	1 computador da secretaria está sem acesso a internet.	FECHADO	2026-08-10 13:33:04.599056	2026-08-14 10:48:13.187922	15		\N	\N	\N	\N	\N
136	16	32	Computador não liga		FECHADO	2026-08-12 12:08:32.737429	2026-08-14 11:09:29.505374	15		\N	\N	\N	\N	\N
137	40	50	Computador não liga		FECHADO	2026-08-20 11:23:43.943363	2026-08-24 10:58:05.283977	15		\N	\N	\N	\N	\N
139	25	40	Problemas de Internet / Rede	Internet e telefone não estão funcionando 	FECHADO	2026-08-21 13:10:17.962166	2026-08-24 10:58:08.169018	15		\N	\N	\N	\N	\N
138	25	40	Problemas de Internet / Rede	Internet e telefone não estão funcionando 	FECHADO	2026-08-20 12:58:39.499397	2026-08-24 10:58:11.023328	15		\N	\N	\N	\N	\N
142	27	42	Problemas de Internet / Rede		FECHADO	2026-09-01 09:29:18.317233	2026-09-01 14:12:49.016219	95	OPA20261175457	\N	\N	\N	\N	\N
143	26	41	Problemas de Internet / Rede	Todos os dias foco swm Internet, e tenho que perder muito tempo resolvendo isso com a empresa street net, por ser constante as quedas de sinal.	FECHADO	2026-09-01 14:18:30.934917	2026-09-02 08:36:10.752517	95	OPA20261177885 o chamado já foi encaminhado para a empresa responsável	\N	\N	\N	\N	\N
140	5	23	Problemas de Internet / Rede	Sem sinal de Internet 	FECHADO	2026-08-25 08:15:49.369928	2026-09-02 08:40:19.64726	95	OPA20261177897. chamado aberto diretaretamente com a empresa responsável	\N	\N	\N	\N	\N
141	17	34	Outros	Sem toner	FECHADO	2026-08-26 14:38:53.075482	2026-09-02 08:40:28.224064	95		\N	\N	\N	\N	\N
144	10	27	Problemas de Internet / Rede	Sem internet 	FECHADO	2026-09-01 14:25:44.986173	2026-09-02 08:42:33.859568	95	OPA20261177905. chamado aberto diretamente com a empresa responsável	\N	\N	\N	\N	\N
148	26	41	Problemas de Internet / Rede	Sem sinal. 	FECHADO	2026-09-08 08:14:43.801499	2026-09-08 09:02:53.161401	95	OPA20261189141	\N	\N	\N	\N	\N
145	18	33	Outros	Papel de parede e senha inicial do computador da secretaria não aparecem mais. Fundo preto,  já entrando automaticamente.	FECHADO	2026-09-01 14:58:08.276431	2026-09-08 11:35:28.594086	15		\N	\N	\N	\N	\N
147	52	104	Problemas de Internet / Rede	Solicito ligação em rede dos computadores com a impressora.	FECHADO	2026-09-04 16:50:02.02146	2026-09-08 11:35:36.394571	15		\N	\N	\N	\N	\N
149	12	49	Problemas de Internet / Rede		FECHADO	2026-09-08 12:54:16.381775	2026-09-09 11:19:41.744395	15		\N	\N	\N	\N	\N
146	32	45	Periféricos (Teclado/Mouse/Monitor)	O teclado está com defeito \nA letra A não está funcionando 	FECHADO	2026-09-02 13:56:14.568063	2026-09-09 11:19:45.412531	15		\N	\N	\N	\N	\N
111	21	37	Erro de Software / Sistema	Preciso de atualização de office em notebook. 	FECHADO	2026-06-30 15:36:35.265816	2026-09-09 13:24:00.125121	15		\N	\N	\N	\N	\N
155	5	23	Problemas de Internet / Rede		FECHADO	2026-09-10 16:45:50.303747	2026-09-11 09:38:37.519484	15		\N	\N	\N	\N	\N
156	6	24	Problemas de Internet / Rede	Sem sinal	FECHADO	2026-09-11 08:30:58.717829	2026-09-11 09:41:14.215724	95	OPA20261197127chamado já foi encaminhado para a empresa	\N	\N	\N	\N	\N
154	25	40	Problemas de Internet / Rede	Internet não está funcionando 	FECHADO	2026-09-10 13:24:00.763675	2026-09-11 09:44:16.541931	95	OPA20261197145 chamado foi encaminhado para a empresa 	\N	\N	\N	\N	\N
153	25	40	Lentidão extrema / Travamento	Computador com a tela travada 	FECHADO	2026-09-10 13:22:53.44282	2026-09-11 14:00:53.456381	15		\N	\N	\N	\N	\N
152	1	18	Periféricos (Teclado/Mouse/Monitor)	Precisamos de cabeamento da impressora para o computador.	FECHADO	2026-09-10 11:55:30.516079	2026-09-11 14:00:56.508973	15		\N	\N	\N	\N	\N
158	10	27	Problemas de Internet / Rede	Escola sem internet, no bairro tem.	FECHADO	2026-09-14 08:19:40.75306	2026-09-14 08:59:23.443723	95	OPA20261200115 Chamado aberto diretamente com a empresa responsável	\N	\N	\N	\N	\N
159	35	48	Computador não liga		FECHADO	2026-09-14 08:56:31.206368	2026-09-14 10:59:40.151589	15		\N	\N	\N	\N	\N
157	15	19	Problemas de Internet / Rede	essa rede pra impressão 	FECHADO	2026-09-11 16:01:40.519729	2026-09-15 08:14:31.537228	95	OPA20261202129 Chamado aberto diretamente com a empresa responsável	\N	\N	\N	\N	\N
161	21	37	Computador não liga	2 computadores da giroteca não estão ligando.	FECHADO	2026-09-14 14:31:53.344463	2026-09-15 10:21:00.412144	15	foi trocado o cabo hdmi	\N	\N	\N	\N	\N
151	27	42	Outros	Senha no Computador não entra 	FECHADO	2026-09-10 11:32:59.125246	2026-09-14 15:37:39.131649	15		\N	\N	\N	\N	\N
160	53	108	Problemas de Internet / Rede		FECHADO	2026-09-14 09:40:08.462187	2026-09-14 15:41:17.798094	95	OPA20261201529 chamado aberto direto com a empresa responsável	\N	\N	\N	\N	\N
150	21	37	Computador não liga	2 computadores da giroteca não ligam, ou ligam com aml contato e perdem acesso à impressora.	FECHADO	2026-09-09 13:39:11.640843	2026-09-15 10:20:46.151076	15	foi trocado o cabo hdmi	\N	\N	\N	\N	\N
164	21	37	Problemas de Internet / Rede	Preciso que troque a senha da internet\n	FECHADO	2026-09-17 15:08:32.247378	2026-09-18 08:36:52.790772	95	OPA20261207423 chamado aberto diretamente com a empresa responsável	\N	\N	\N	\N	\N
162	1	18	Problemas de Internet / Rede		FECHADO	2026-09-15 12:39:23.183874	2026-09-15 16:14:04.777676	15		\N	\N	\N	\N	\N
163	25	40	Problemas de Internet / Rede	Sem sinal de Internet 	FECHADO	2026-09-17 11:44:08.954847	2026-09-18 08:31:32.977828	95	OPA20261207417 chamado aberto diretamente com a empresa responsável 	\N	\N	\N	\N	\N
172	12	49	Outros	A rede da impressora mudou e precisamos colocar a impressora na rede. aqui no anchieta a impressora é longe dos computadores.	FECHADO	2026-09-30 12:01:50.285551	2026-10-01 08:34:34.867175	95		\N	\N	\N	\N	\N
173	34	47	Problemas de Internet / Rede	Estamos sem Internet na unidade desde segunda-feira 	FECHADO	2026-10-01 10:06:23.710266	2026-10-01 13:52:25.693142	15		\N	\N	\N	\N	\N
170	26	41	Outros	Não imprimi quando o comando é enviado para impressora.	FECHADO	2026-09-29 10:15:01.048557	2026-10-01 15:44:01.438527	15		\N	\N	\N	\N	\N
171	19	35	Problemas de Internet / Rede	Internet funcionando mas a da biblioteca dando conectada mas sem internet.  Já reiniciamos modem e a única que não funcionou foi essa.	FECHADO	2026-09-30 09:12:16.686309	2026-10-02 11:18:49.615546	15		\N	\N	\N	\N	\N
175	31	22	Problemas de Internet / Rede	Solicito por gentileza ajuda com a internet na secretaria da escola.	FECHADO	2026-10-08 04:18:07.158362	2026-10-13 08:06:57.15145	15		\N	\N	\N	\N	\N
176	31	22	Problemas de Internet / Rede	Solicito por gentileza ajuda com a internet na secretaria da escola.	FECHADO	2026-10-08 04:18:07.158891	2026-10-13 08:07:00.138653	15		\N	\N	\N	\N	\N
177	31	22	Problemas de Internet / Rede	Solicito por gentileza ajuda com a internet na secretaria da escola.	FECHADO	2026-10-08 04:18:07.159982	2026-10-13 08:07:05.007884	15		\N	\N	\N	\N	\N
178	23	52	Outros	O computador está pedindo para redefinir a senha. Todos os computadores da unidade.	FECHADO	2026-10-09 13:28:25.603949	2026-10-13 12:49:18.269957	15		\N	\N	\N	\N	\N
179	23	52	Outros	Telefone está inoperante 	FECHADO	2026-10-09 13:28:54.610081	2026-10-13 12:49:22.247227	15		\N	\N	\N	\N	\N
180	23	52	Problemas de Internet / Rede		FECHADO	2026-10-13 07:28:13.183808	2026-10-13 12:49:27.275012	15		\N	\N	\N	\N	\N
182	34	47	Computador não liga		FECHADO	2026-10-13 09:29:13.671023	2026-10-13 12:49:33.214007	15		\N	\N	\N	\N	\N
181	2	102	Outros	Esta com a senha trocada e ninguém descobriu qual é 	FECHADO	2026-10-13 08:37:12.392686	2026-10-19 10:46:12.076542	15		\N	\N	\N	\N	\N
183	19	35	Outros	Bom dia\nO computador da secretaria não aceita a senha e ao tentar redefinir agora não temos acesso.	FECHADO	2026-10-20 09:29:57.726957	2026-10-20 15:16:38.150583	15		\N	\N	\N	\N	\N
186	19	35	Problemas de Internet / Rede	Internet apresentando lentidão e caindo em alguns momentos. Já reiniciamos e não teve melhora.	FECHADO	2026-10-21 10:49:28.155283	2026-10-22 08:08:48.72719	15		\N	\N	\N	\N	\N
184	22	38	Outros	Conectar computadores e impressoras via cabo.	FECHADO	2026-10-20 15:57:19.677567	2026-10-22 08:09:03.667249	15		\N	\N	\N	\N	\N
187	5	23	Problemas de Internet / Rede	A Rede dedicada da StreetNet não tem sinal. Esta desconectada pois a secretaria precisa de internet.	FECHADO	2026-10-22 08:47:59.063619	2026-10-22 13:43:22.392872	15		\N	\N	\N	\N	\N
185	5	23	Computador não liga		FECHADO	2026-10-21 08:41:25.234362	2026-10-22 13:43:24.862861	15		\N	\N	\N	\N	\N
188	32	45	Computador não liga	Fazer instalação no computador novo.\nTrazer o cabo do computador 	FECHADO	2026-10-22 11:24:45.898033	2026-10-28 08:03:49.564516	15		\N	\N	\N	\N	\N
189	24	39	Computador não liga	O computador da Secretaria não liga	FECHADO	2026-11-03 11:02:21.567879	2026-11-04 09:09:22.130272	15		\N	\N	\N	\N	\N
192	25	40	Erro de Software / Sistema		FECHADO	2026-11-09 12:52:06.801539	2026-11-09 14:44:24.207994	15		\N	\N	\N	\N	\N
190	19	35	Problemas de Internet / Rede	Internet oscilando bastante, no momento sem internet.	FECHADO	2026-11-05 10:32:09.721385	2026-11-09 14:44:28.961859	15		\N	\N	\N	\N	\N
191	23	52	Problemas de Internet / Rede	Computador sem internet 	FECHADO	2026-11-05 11:11:16.777772	2026-11-10 08:20:59.860265	15		\N	\N	\N	\N	\N
194	23	52	Problemas de Internet / Rede		FECHADO	2026-11-10 09:27:11.211928	2026-11-12 08:00:45.915647	15		\N	\N	\N	\N	\N
193	12	49	Outros		FECHADO	2026-11-10 08:27:15.064641	2026-11-12 09:00:12.046507	15		\N	\N	\N	\N	\N
199	19	35	Problemas de Internet / Rede	Internet apresentando quedas constantes! E quando conecta não conseguimos navegar.	FECHADO	2026-11-10 13:55:40.989639	2026-11-12 09:15:21.242907	15		\N	\N	\N	\N	\N
197	26	41	Problemas de Internet / Rede	EStamos sem Internet e não consigo finalizar atendimento com a Street Net	FECHADO	2026-11-10 11:59:36.123882	2026-11-12 09:15:51.829909	15		\N	\N	\N	\N	\N
196	34	47	Problemas de Internet / Rede		FECHADO	2026-11-10 09:29:55.269703	2026-11-12 10:02:15.237019	15		\N	\N	\N	\N	\N
195	34	47	Computador não liga		FECHADO	2026-11-10 09:29:25.852659	2026-11-12 10:02:18.784781	15		\N	\N	\N	\N	\N
198	29	44	Computador não liga	instalar computador na sala dos professores	FECHADO	2026-11-10 12:51:35.607625	2026-11-12 16:04:23.093895	15		\N	\N	\N	\N	\N
200	1	18	Outros	compultador não se comunica com a internet e a impressora	FECHADO	2026-11-11 12:25:57.169154	2026-11-12 16:04:26.639377	15		\N	\N	\N	\N	\N
201	20	36	Periféricos (Teclado/Mouse/Monitor)	Monitor apresentando tela azul. \nObservação: Em caso de substituição, por favor, monitor com HDMI.	FECHADO	2026-11-16 11:54:03.631881	2026-11-17 10:56:39.794757	15		\N	\N	\N	\N	\N
204	52	104	Problemas de Internet / Rede	Cheguei a creche e estava sem internet 	FECHADO	2026-11-23 07:04:07.988687	2026-11-23 14:50:27.370318	15		\N	\N	\N	\N	\N
205	24	39	Problemas de Internet / Rede	Sem internet e sem telefone	FECHADO	2026-11-23 10:21:06.903741	2026-11-23 14:50:34.081166	15		\N	\N	\N	\N	\N
202	27	42	Computador não liga		FECHADO	2026-11-19 12:40:31.211324	2026-11-23 14:51:06.025035	15		\N	\N	\N	\N	\N
206	3	74	Problemas de Internet / Rede	Parou de funcionar. A luz do roteador está acesa, mas sem rede de internet 	FECHADO	2026-11-24 14:56:00.118224	2026-11-26 14:50:31.492111	15		\N	\N	\N	\N	\N
207	35	48	Problemas de Internet / Rede		FECHADO	2026-11-27 08:31:55.391267	2026-11-27 15:51:41.920186	95	OPA20261369947 o chamado foi aberto diretamente com a empresa!	\N	\N	\N	\N	\N
212	1	18	Erro de Software / Sistema	pacote office não abre, solicito suporte. 	FECHADO	2026-12-02 13:51:31.65803	2026-12-03 10:51:35.404387	95	resolvido	\N	\N	\N	\N	\N
211	20	36	Erro de Software / Sistema	Aplicativos Microsoft Word, Excel...parou de funcionar. \nMensagem: Produto não licenciado...	FECHADO	2026-12-02 10:49:45.42477	2026-12-03 10:51:47.690407	95	Resolvido	\N	\N	\N	\N	\N
215	17	34	Erro de Software / Sistema	office não funciona	FECHADO	2026-12-03 11:03:32.147411	2026-12-03 11:04:36.366455	76	resolvido remotamente	\N	\N	\N	\N	\N
217	32	45	Erro de Software / Sistema	Computador da direção\nA tela está tremendo 	ABERTO	2026-12-03 11:11:27.546966	\N	\N	\N	\N	\N	\N	\N	\N
216	32	45	Erro de Software / Sistema	O word não está funcionando \nComputador da secretaria 	FECHADO	2026-12-03 11:10:04.879455	2026-12-07 11:02:47.693607	76	resolvido	\N	\N	\N	\N	\N
208	21	37	Problemas de Internet / Rede	A internet não está funcionandona sala da giroteca\n	FECHADO	2026-11-27 10:58:54.479652	2026-12-07 15:43:04.407668	112	internet   em funcionamento  chamado finalizado 07/12/2026	\N	\N	\N	\N	\N
203	5	23	Computador não liga		FECHADO	2026-11-19 15:48:20.091121	2026-12-10 15:53:02.153278	112	equipamento aguardando peças a orçamento ja foi entregue ao diretor dia 10/12/2026 	\N	\N	\N	\N	\N
209	21	37	Lentidão extrema / Travamento	Notebook lento e travando	FECHADO	2026-11-30 08:45:31.976707	2026-12-14 12:11:55.296444	112	foi feita a formatação  dia 14/12/2026	\N	\N	\N	\N	\N
218	7	25	Erro de Software / Sistema	O word nem o Excel abrem 	FECHADO	2026-12-03 11:30:31.953281	2026-12-03 14:20:17.88048	76	resolvido remotamente	\N	\N	\N	\N	\N
210	31	22	Problemas de Internet / Rede	Computador desconectado da Internet	FECHADO	2026-12-02 06:44:37.487955	2026-12-04 12:01:20.155844	76	Internet voltou a funcionar. Confirmado com Diretora em 04/12/26 às 12:00hs	\N	\N	\N	\N	\N
220	35	48	Outros	Cabear a unidade escolar. 	ABERTO	2026-12-07 12:28:01.121929	\N	\N	\N	\N	\N	\N	\N	\N
213	34	47	Problemas de Internet / Rede		FECHADO	2026-12-03 09:13:10.092898	2026-12-07 14:42:50.900296	112	diretora informou que a internet ja esta em operação  dia 07/12/2026	\N	\N	\N	\N	\N
219	23	52	Problemas de Internet / Rede	Computador sem acesso a internet 	FECHADO	2026-12-04 15:05:20.595146	2026-12-07 14:45:19.256877	112	Diretora informou que a internet ja esta em fucionamento  dia 07/12/2026	\N	\N	\N	\N	\N
214	17	34	Outros	O computador não mostra os email atualizados. Parou no mês de setembro.	FECHADO	2026-12-03 09:50:32.23507	2026-12-07 16:20:34.952975	112	foi orientado  a direção a abrir chamado de reset de senha do e-mail  institucional  chamado finalizado  dia 07/12/2026	\N	\N	\N	\N	\N
223	23	52	Outros	Manutenção de computador \nNão está conectando à internet 	ABERTO	2026-12-09 10:34:21.118499	\N	\N	\N	\N	\N	\N	\N	\N
224	13	111	Computador não liga	Gostaria de solicitar a ampliação da rede de Internet (wi fi)da escola. O material já foi providenciado e estamos no aguardo	ABERTO	2026-12-09 10:55:35.093954	\N	\N	\N	\N	\N	\N	\N	\N
225	13	111	Computador não liga	Deixo registrado que ainda não tenho l acesso aos registros das câmeras de filmagem da escola.\nAssumi a gestão em 03/11 e ainda não possuo o acesso às imagens das câmeras.\nNão foi concluído o cadastro da senha de acesso.	ABERTO	2026-12-09 10:58:44.334162	\N	\N	\N	\N	\N	\N	\N	\N
221	11	28	Problemas de Internet / Rede	Computador não  acessa a interner	FECHADO	2026-12-09 09:15:07.194669	2026-12-09 13:26:51.006501	112	tecnico foi ao local dia 09/12/2026    equipamento ja esta funcionado o fio estava fora da porta de rede  	\N	\N	\N	\N	\N
226	18	33	Problemas de Internet / Rede	Sem sinal de Internet 	FECHADO	2026-12-09 16:07:50.419627	2026-12-10 08:58:05.852393	95	OPA20261404749. chamado enaminhado para a empresa!	\N	\N	\N	\N	\N
228	19	35	Problemas de Internet / Rede	Estamos sem internet 	FECHADO	2026-12-10 08:57:49.025563	2026-12-10 08:59:05.428825	95	OPA20261404721. Chamado encaminhado para a empresa!	\N	\N	\N	\N	\N
230	19	35	Problemas de Internet / Rede	Escola Alberto Pirro sem internet. 	FECHADO	2026-12-10 10:04:56.899055	2026-12-10 10:29:44.933868	95	.	\N	\N	\N	\N	\N
222	6	24	Problemas de Internet / Rede	Desde segunda feira um caminhão rebentou o fio. Tentei pedir por aqui, mas estava dando erro. Solicitei pelo WhatsApp. Continuamos sem internet.	FECHADO	2026-12-09 10:01:53.043479	2026-12-10 15:53:57.782164	112	Foi feita a subistituiçao do roteador  internet ja esta em funcionamento dia 10/12/2026 	\N	\N	\N	\N	\N
231	32	45	Erro de Software / Sistema	Problema no word \nComputador da secretária 	FECHADO	2026-12-11 09:31:22.73298	2026-12-11 11:15:28.572257	112	foi efetuada a troca do pacote office  pelo libreoffice	\N	\N	\N	\N	\N
232	20	36	Problemas de Internet / Rede	Pedimos, por gentileza, trocar a senha do wi-fi do login Escola Conectada, pois a antiga, não está funcionando.	ABERTO	2026-12-14 09:27:25.890676	\N	\N	\N	EQUIPAMENTO_PROPRIO	\N	\N	\N	\N
229	27	42	Computador não liga		FECHADO	2026-12-10 09:10:11.138208	2026-12-14 11:44:30.409953	112	foi efetuado  a troca da senha dia 14/12/2026	\N	\N	\N	\N	\N
227	40	50	Computador não liga	Computador,não está iniciando.	FECHADO	2026-12-09 22:02:26.750472	2026-12-14 12:50:45.324571	112	foi realizada a formataçao do equipamento dia 14/12/2026 	\N	\N	\N	\N	\N
\.


--
-- Data for Name: chamados_impressora; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.chamados_impressora (id, impressora_id, tipo, status, motivo, observacoes, data_abertura, data_fechamento, tempo_decorrido, contador_encerramento, relatorio_tecnico, tecnico_id, modalidade_equipamento, bem_contratado_id, equipamento_codigo, equipamento_tipo, equipamento_setor) FROM stdin;
41	17	recarga	FECHADO	\N	\N	2026-03-04 09:28:03.211304	2026-03-06 08:07:50.646701	\N	57778	Recarga	16	\N	\N	\N	\N	\N
38	18	recarga	FECHADO	\N	\N	2026-03-03 12:18:39.514204	2026-03-06 08:08:33.685762	\N	81330	Recarga	16	\N	\N	\N	\N	\N
39	47	recarga	FECHADO	\N	\N	2026-03-03 17:09:04.302878	2026-03-06 08:08:57.279396	\N	1576	Recarga	16	\N	\N	\N	\N	\N
76	57	manutencao	FECHADO	Está amassando papel		2026-03-20 10:03:31.600428	2026-03-23 09:39:15.482257	\N	81356	Manutenção 	16	\N	\N	\N	\N	\N
13	7	recarga	FECHADO	\N	\N	2026-02-23 10:57:16.119426	2026-02-23 11:03:45.488373	\N	87388	Troca de tonner 	16	\N	\N	\N	\N	\N
19	45	recarga	FECHADO	\N	\N	2026-02-24 11:52:27.273984	2026-02-24 11:54:34.519915	\N	88538	.	16	\N	\N	\N	\N	\N
16	43	recarga	FECHADO	\N	\N	2026-02-24 10:24:19.493478	2026-02-24 12:05:46.338805	\N	62471	.	16	\N	\N	\N	\N	\N
17	16	recarga	FECHADO	\N	\N	2026-02-24 10:47:55.965787	2026-02-25 09:22:20.450676	\N	11905	Recarga	16	\N	\N	\N	\N	\N
18	6	recarga	FECHADO	\N	\N	2026-02-24 11:12:46.353749	2026-02-25 10:15:40.405053	\N	62231	Recarga	16	\N	\N	\N	\N	\N
14	5	recarga	FECHADO	\N	\N	2026-02-23 18:14:22.743894	2026-02-25 10:29:26.20428	\N	64396	Recarga	16	\N	\N	\N	\N	\N
42	36	recarga	FECHADO	\N	\N	2026-03-04 15:33:17.271609	2026-03-06 08:19:41.833029	\N	7794	Recarga 	16	\N	\N	\N	\N	\N
21	10	recarga	FECHADO	\N	\N	2026-02-25 12:16:13.330578	2026-02-26 09:11:57.116745	\N	82275	Recarga 	16	\N	\N	\N	\N	\N
15	42	recarga	FECHADO	\N	\N	2026-02-24 10:23:38.764428	2026-02-26 09:55:14.186954	\N	19462	Recarga de tinta pt e amarela 	16	\N	\N	\N	\N	\N
20	13	recarga	FECHADO	\N	\N	2026-02-24 16:14:30.957558	2026-02-26 10:17:15.392115	\N	5885	Recarga 	16	\N	\N	\N	\N	\N
26	31	recarga	FECHADO	\N	\N	2026-02-26 08:52:59.390342	2026-02-26 14:23:24.079402	\N	110685	Recarga 	16	\N	\N	\N	\N	\N
28	8	recarga	FECHADO	\N	\N	2026-02-26 15:47:42.984273	2026-02-27 11:23:18.953492	\N	108838	Recarga 	16	\N	\N	\N	\N	\N
29	21	manutencao	FECHADO	Outros - Ver observações	A impressora não está conectando aos computadores para impressão.	2026-02-26 21:13:25.03388	2026-02-27 11:27:34.234674	\N	108838	Recarga e reconexão com a internet 	16	\N	\N	\N	\N	\N
25	17	manutencao	FECHADO	Outros - Ver observações	Cabo de força de um PC não está funcionando.	2026-02-25 18:14:51.372602	2026-02-27 11:46:12.968133	\N	1	CHAMADO CANCELADO POR SE TRATAR DE MANUTENÇÃO DE COMPUTADOR E NÃO DE IMPRESSORA	72	\N	\N	\N	\N	\N
27	1	recarga	FECHADO	\N	\N	2026-02-26 10:16:51.967537	2026-02-27 12:11:01.294591	\N	3673	Recarga	16	\N	\N	\N	\N	\N
30	16	manutencao	FECHADO	Impressão com falhas		2026-02-27 09:15:03.69575	2026-03-02 10:06:26.480356	\N	11920	Pedido de manutenção para “linhas na impressão” mas após o teste feito nenhuma linha saiu nas impressões 	16	\N	\N	\N	\N	\N
31	49	manutencao	FECHADO	Impressão com falhas		2026-02-27 09:15:18.356833	2026-03-02 10:07:37.405896	\N	37736	Linhas na impressão causa das por poeira na máquina 	16	\N	\N	\N	\N	\N
33	31	recarga	FECHADO	\N	\N	2026-03-02 09:22:52.132588	2026-03-04 08:18:18.65187	\N	110685	Recarga 	16	\N	\N	\N	\N	\N
34	24	manutencao	FECHADO	Outros - Ver observações	Configuração de impressora na rede.	2026-03-02 09:57:26.178767	2026-03-04 11:09:55.323376	\N	71764	.	16	\N	\N	\N	\N	\N
35	4	recarga	FECHADO	\N	\N	2026-03-02 14:37:56.759903	2026-03-04 11:11:44.028096	\N	22657	Recarga 	16	\N	\N	\N	\N	\N
36	32	recarga	FECHADO	\N	\N	2026-03-03 09:58:41.169814	2026-03-05 08:26:57.747086	\N	1	.	16	\N	\N	\N	\N	\N
37	32	manutencao	FECHADO	Outros - Ver observações	Não está fazendo cópias frente e verso.	2026-03-03 09:59:41.243392	2026-03-05 08:27:05.38821	\N	1	.	16	\N	\N	\N	\N	\N
43	3	recarga	FECHADO	\N	\N	2026-03-05 11:20:18.432325	2026-03-06 08:20:09.023575	\N	989	Recarga	16	\N	\N	\N	\N	\N
44	20	recarga	FECHADO	\N	\N	2026-03-05 11:35:06.958442	2026-03-06 08:20:28.432535	\N	42078	Recarga	16	\N	\N	\N	\N	\N
45	43	recarga	FECHADO	\N	\N	2026-03-05 13:31:57.919343	2026-03-09 08:40:47.447704	\N	8172	.	16	\N	\N	\N	\N	\N
50	54	recarga	FECHADO	\N	\N	2026-03-09 08:45:08.65167	2026-03-10 08:12:05.808297	\N	52394	Recarga	16	\N	\N	\N	\N	\N
51	53	recarga	FECHADO	\N	\N	2026-03-09 09:07:32.474642	2026-03-10 08:38:12.744347	\N	65635	Recarga	16	\N	\N	\N	\N	\N
52	19	recarga	FECHADO	\N	\N	2026-03-09 11:06:03.603757	2026-03-10 08:38:38.958769	\N	91414	Recarga	16	\N	\N	\N	\N	\N
54	5	manutencao	FECHADO	Impressão com falhas		2026-03-09 15:47:19.044764	2026-03-10 08:39:05.902984	\N	64396	Recarga	16	\N	\N	\N	\N	\N
55	7	recarga	FECHADO	\N	\N	2026-03-09 16:06:07.634895	2026-03-10 08:39:27.905335	\N	87388	Recarga	16	\N	\N	\N	\N	\N
53	4	manutencao	FECHADO	Outros - Ver observações	Após troca de cartucho a impressora ficou desconfigurada.	2026-03-09 13:26:56.920121	2026-03-11 09:29:45.786856	\N	22738	Manutenção 	16	\N	\N	\N	\N	\N
49	32	manutencao	FECHADO	Outros - Ver observações	Preciso de conexão dos computadores com a impressora. 	2026-03-06 14:38:05.067571	2026-03-12 09:28:00.077974	\N	1500	Manutenção 	16	\N	\N	\N	\N	\N
59	33	recarga	FECHADO	\N	\N	2026-03-12 07:58:28.790952	2026-03-12 13:55:37.493365	\N	75623	Recarga 	16	\N	\N	\N	\N	\N
58	10	recarga	FECHADO	\N	\N	2026-03-11 14:34:09.344066	2026-03-12 13:55:51.456597	\N	5682	Recarga	16	\N	\N	\N	\N	\N
47	2	recarga	FECHADO	\N	\N	2026-03-05 15:44:49.396538	2026-03-13 08:30:14.289214	\N	2205	Chamado duplicado 	16	\N	\N	\N	\N	\N
46	21	manutencao	FECHADO	Outros - Ver observações	Lentidão para copiar, falta de conecção direta pelo computador/celular e via cabo nos computadores	2026-03-05 15:08:11.723413	2026-03-13 08:45:58.281151	\N	139011	Manutencao 	16	\N	\N	\N	\N	\N
48	46	manutencao	FECHADO	Outros - Ver observações	A impressora não está instalada nos novos computadores.	2026-03-06 09:45:41.950055	2026-03-13 08:46:28.661483	\N	8168	Manutenção 	16	\N	\N	\N	\N	\N
57	2	manutencao	FECHADO	Outros - Ver observações	recarga de cartucho 	2026-03-11 13:14:11.020137	2026-03-16 08:23:08.497742	\N	2312	Recarga	16	\N	\N	\N	\N	\N
61	35	recarga	FECHADO	\N	\N	2026-03-12 16:20:21.130542	2026-03-16 08:23:28.020636	\N	5848	Recarga	16	\N	\N	\N	\N	\N
56	9	recarga	FECHADO	\N	\N	2026-03-10 12:07:38.048565	2026-03-16 08:23:46.908485	\N	3280	Recarga	16	\N	\N	\N	\N	\N
60	18	manutencao	FECHADO	Outros - Ver observações	Bandeija agarrando, não tira cópia do puxador da parte de cima	2026-03-12 14:53:34.761669	2026-03-16 10:02:20.83775	\N	83458	Manutenção 	16	\N	\N	\N	\N	\N
62	34	recarga	FECHADO	\N	\N	2026-03-16 08:48:39.138846	2026-03-17 09:05:08.762806	\N	5073	Recarga e manutenção 	16	\N	\N	\N	\N	\N
63	16	recarga	FECHADO	\N	\N	2026-03-16 09:09:51.929639	2026-03-18 08:15:59.208018	\N	11920	Recarga cor preto e amarelo 	16	\N	\N	\N	\N	\N
65	13	recarga	FECHADO	\N	\N	2026-03-16 16:08:37.769987	2026-03-18 09:34:02.951828	\N	6132	Recarga	16	\N	\N	\N	\N	\N
66	14	recarga	FECHADO	\N	\N	2026-03-17 14:20:43.884565	2026-03-18 13:39:46.203971	\N	22264	Recarga	16	\N	\N	\N	\N	\N
73	5	recarga	FECHADO	\N	\N	2026-03-19 14:31:22.92849	2026-03-19 16:44:08.966381	\N	69570	Recarga	16	\N	\N	\N	\N	\N
68	26	recarga	FECHADO	\N	\N	2026-03-18 11:30:01.301764	2026-03-19 16:44:28.592434	\N	58497	Recarga	16	\N	\N	\N	\N	\N
67	29	recarga	FECHADO	\N	\N	2026-03-18 11:15:41.318238	2026-03-19 16:44:47.573373	\N	64974	Recarga	16	\N	\N	\N	\N	\N
64	6	recarga	FECHADO	\N	\N	2026-03-16 10:58:44.506573	2026-03-19 16:45:35.232371	\N	66131	Recarga	16	\N	\N	\N	\N	\N
72	15	recarga	FECHADO	\N	\N	2026-03-19 14:31:04.851257	2026-03-20 08:09:06.154167	\N	60523	Pedido cancelado 	16	\N	\N	\N	\N	\N
71	32	recarga	FECHADO	\N	\N	2026-03-19 14:26:53.365896	2026-03-20 09:08:29.370362	\N	14643	Recarga	16	\N	\N	\N	\N	\N
74	25	recarga	FECHADO	\N	\N	2026-03-19 14:33:25.978644	2026-03-20 10:52:34.880818	\N	3635	Recarga 	16	\N	\N	\N	\N	\N
70	8	recarga	FECHADO	\N	\N	2026-03-19 14:21:12.171242	2026-03-23 08:27:26.072684	\N	75449	Recarga 	16	\N	\N	\N	\N	\N
75	23	manutencao	FECHADO	Outros - Ver observações	Não copia, não puxa papel da bandeja 2, atola papel com muita frequência 	2026-03-20 10:02:14.220136	2026-03-23 09:18:07.369152	\N	13721	Manutenção 	16	\N	\N	\N	\N	\N
77	10	recarga	FECHADO	\N	\N	2026-03-20 14:20:32.647298	2026-03-23 12:27:45.607449	\N	8496	Recarga	16	\N	\N	\N	\N	\N
81	4	recarga	FECHADO	\N	\N	2026-03-23 16:59:41.737177	2026-03-24 10:55:25.248384	\N	23396	Recarga	16	\N	\N	\N	\N	\N
78	46	manutencao	FECHADO	Outros - Ver observações	Papel atolado	2026-03-23 15:49:45.997272	2026-03-25 08:11:40.424534	\N	8399	Papel atolado retirado 	16	\N	\N	\N	\N	\N
80	36	recarga	FECHADO	\N	\N	2026-03-23 16:28:04.047218	2026-03-26 08:05:38.796337	\N	7812	Recarga 	16	\N	\N	\N	\N	\N
40	57	recarga	FECHADO	\N	\N	2026-03-03 19:16:06.12817	2026-03-06 08:12:04.827022	\N	13667	Recarga	16	\N	\N	\N	\N	\N
324	23	recarga	FECHADO	\N	\N	2026-10-13 15:57:41.050553	2026-10-14 11:49:25.024371	\N	151837	Troca do tonner 	100	\N	\N	\N	\N	\N
69	18	manutencao	FECHADO	Outros - Ver observações	Soltou uma mola e uma peça da bandeira de baixo.\n	2026-03-18 18:01:00.595713	2026-03-24 09:51:26.264088	\N	83458	Manutenção, pedido de uma bandeja nova para a máquina da unidade, a máquina ainda está funcionando, mas a bandeja será trocada assim que chegar uma nova.	16	\N	\N	\N	\N	\N
82	23	manutencao	FECHADO	Outros - Ver observações	Aparece erro na tela\nErro: CA.C3.1A.0B	2026-03-25 11:18:24.076912	2026-03-31 16:12:49.020051	\N	0	Feito pelo tecnico wallace	16	\N	\N	\N	\N	\N
84	18	recarga	FECHADO	\N	\N	2026-03-26 11:16:01.114202	2026-03-31 16:13:09.607852	\N	0	Feito pelo tecnico wallace	16	\N	\N	\N	\N	\N
85	7	recarga	FECHADO	\N	\N	2026-03-26 19:45:03.239419	2026-03-31 16:13:23.758516	\N	0	Feito pelo tecnico wallace	16	\N	\N	\N	\N	\N
86	39	recarga	FECHADO	\N	\N	2026-03-26 19:45:26.871428	2026-03-31 16:13:36.823367	\N	0	feito pelo tecnico wallace	16	\N	\N	\N	\N	\N
87	10	recarga	FECHADO	\N	\N	2026-03-27 08:40:50.121113	2026-03-31 16:13:43.814391	\N	0	feito pelo tecnico wallace\n	16	\N	\N	\N	\N	\N
88	26	recarga	FECHADO	\N	\N	2026-03-27 12:57:56.756196	2026-03-31 16:13:48.795598	\N	0	feito pelo tecnico wallace	16	\N	\N	\N	\N	\N
89	52	manutencao	FECHADO	Impressão com falhas		2026-03-27 15:53:22.83461	2026-03-31 16:13:54.114788	\N	0	feito pelo tecnico wallace	16	\N	\N	\N	\N	\N
90	43	recarga	FECHADO	\N	\N	2026-03-30 15:21:50.199716	2026-03-31 16:14:08.29689	\N	0	feito pelo tecnico wallace	16	\N	\N	\N	\N	\N
94	19	recarga	FECHADO	\N	\N	2026-03-31 10:49:44.87489	2026-03-31 16:14:19.657087	\N	0	feito pelo tecnico wallace	16	\N	\N	\N	\N	\N
108	54	recarga	FECHADO	\N	\N	2026-04-09 09:49:21.774054	2026-04-09 09:59:03.054524	\N	106	. 	93	\N	\N	\N	\N	\N
105	48	recarga	FECHADO	\N	\N	2026-04-08 10:50:39.52917	2026-04-09 13:44:14.175442	\N	34407	TOTAL GERAL (IMPRESSOES EQUIVALENTES)	93	\N	\N	\N	\N	\N
100	31	recarga	FECHADO	\N	\N	2026-04-06 09:43:47.835791	2026-04-09 13:45:53.670416	\N	3474	STATUS SUPRIMENTOS. RELATÓRIO REFERENTE A PÁGINAS IMPRESSAS COM O TONNER ANTERIOR	93	\N	\N	\N	\N	\N
112	53	recarga	FECHADO	\N	\N	2026-04-09 12:11:45.538074	2026-04-09 13:47:26.952049	\N	88562	TOTAL GERAL (IMPRESSOES EQUIVALENTES)	93	\N	\N	\N	\N	\N
104	21	recarga	FECHADO	\N	\N	2026-04-08 09:19:44.379255	2026-04-09 15:13:33.957209	\N	7656	RELATORIO STATUS. PAGINAS IMPRESSAS COM O SUPRIMENTO ANTERIOR	93	\N	\N	\N	\N	\N
92	24	recarga	FECHADO	\N	\N	2026-03-31 09:34:31.797023	2026-04-09 15:40:45.33415	\N	1874	RELATORIO DE STATUS (PAGINAS IMPRESSAS COM O SUPRIMENTO ANTERIOR)	93	\N	\N	\N	\N	\N
113	14	recarga	FECHADO	\N	\N	2026-04-09 17:50:55.042627	2026-04-13 11:32:14.712484	\N	8432	.	93	\N	\N	\N	\N	\N
96	27	recarga	FECHADO	\N	\N	2026-04-01 14:03:54.387942	2026-04-13 11:33:50.704561	\N	7750	.	93	\N	\N	\N	\N	\N
109	6	recarga	FECHADO	\N	\N	2026-04-09 09:59:37.360931	2026-04-13 11:34:21.490532	\N	6025	.	93	\N	\N	\N	\N	\N
114	10	recarga	FECHADO	\N	\N	2026-04-10 08:40:40.150107	2026-04-13 16:39:34.452968	\N	8685	.	93	\N	\N	\N	\N	\N
93	2	manutencao	FECHADO	Impressão com falhas		2026-03-31 10:04:26.88498	2026-04-16 14:48:31.871793	\N	32568	EQUIPAMENTO ENCONTRADO NO LOCAL ESTÁ FUNCIONANDO NORMALMENTE, SÓ ESTÁ COM O NÍVEL DE TONER BAIXO. 	92	\N	\N	\N	\N	\N
83	3	manutencao	FECHADO	Outros - Ver observações	Não está imprimindo do computador novo 	2026-03-25 11:26:30.748399	2026-04-16 14:50:53.795324	\N	24628	EQUIPAMENTO NÃO APRESENTA PROBLEMA DE REDE. EQUIPAMENTO OK.	92	\N	\N	\N	\N	\N
98	13	manutencao	FECHADO	Outros - Ver observações	Desliga sozinha. Diz que está  aquecida estando fria	2026-04-01 16:13:51.18717	2026-04-16 14:52:55.3214	\N	90480	EQUIPAMENTO COM NÍVEL DE TONER BAIXO. EQUIPAMENTO OK.	92	\N	\N	\N	\N	\N
101	35	manutencao	FECHADO	Outros - Ver observações	As duas impressoras apresentam a mensagem de papel preso.	2026-04-06 12:26:23.907168	2026-04-16 14:54:38.316699	\N	106909	RETIRADO PAPEL PRESO NA UNIDADE DE DAÍDA E LIMPEZA NO SENSOR. EQUIPAMENTO OK.	92	\N	\N	\N	\N	\N
118	5	recarga	FECHADO	\N	\N	2026-04-13 13:12:16.080058	2026-04-17 12:44:11.191613	\N	7465	.	93	\N	\N	\N	\N	\N
120	10	recarga	FECHADO	\N	\N	2026-04-13 16:44:27.070468	2026-04-17 12:44:47.198514	\N	4447	.	93	\N	\N	\N	\N	\N
116	20	recarga	FECHADO	\N	\N	2026-04-13 10:49:35.911192	2026-04-17 12:45:25.200238	\N	9955	.	93	\N	\N	\N	\N	\N
122	17	recarga	FECHADO	\N	\N	2026-04-14 09:44:45.3155	2026-04-17 12:45:47.041183	\N	7444	.	93	\N	\N	\N	\N	\N
117	19	recarga	FECHADO	\N	\N	2026-04-13 10:50:30.472831	2026-04-17 12:46:03.401894	\N	8999	.	93	\N	\N	\N	\N	\N
126	26	recarga	FECHADO	\N	\N	2026-04-16 13:27:01.733018	2026-04-17 12:48:51.418904	\N	7506	.	93	\N	\N	\N	\N	\N
130	29	recarga	FECHADO	\N	\N	2026-04-27 09:57:27.764353	2026-04-28 09:53:35.56989	\N	72982	.	93	\N	\N	\N	\N	\N
129	10	recarga	FECHADO	\N	\N	2026-04-27 08:17:40.09914	2026-04-28 09:54:31.459244	\N	16866	.	93	\N	\N	\N	\N	\N
128	15	recarga	FECHADO	\N	\N	2026-04-22 14:33:29.713198	2026-04-28 09:55:02.342168	\N	68291	.	93	\N	\N	\N	\N	\N
135	42	recarga	FECHADO	\N	\N	2026-04-28 13:39:13.365526	2026-04-28 13:41:09.237991	\N	27450	.	93	\N	\N	\N	\N	\N
111	34	recarga	FECHADO	\N	\N	2026-04-09 11:10:49.946917	2026-04-28 16:54:04.842326	\N	10155	.	93	\N	\N	\N	\N	\N
99	11	recarga	FECHADO	\N	\N	2026-04-06 09:10:27.581434	2026-04-28 16:55:12.451327	\N	4220	.\n	93	\N	\N	\N	\N	\N
106	4	recarga	FECHADO	\N	\N	2026-04-08 10:54:22.047521	2026-04-28 16:56:45.832692	\N	48012	.	93	\N	\N	\N	\N	\N
95	2	recarga	FECHADO	\N	\N	2026-03-31 14:07:55.832957	2026-04-28 16:58:55.442903	\N	5175	.	93	\N	\N	\N	\N	\N
97	16	recarga	FECHADO	\N	\N	2026-04-01 16:10:26.568805	2026-04-28 16:59:43.604206	\N	19071	.	93	\N	\N	\N	\N	\N
127	21	manutencao	FECHADO	Outros - Ver observações	Bom dia, atolou um papel. Retirei, mas não reconheceu a retirada. Tem como me orientar para ver se volta a funcionar.	2026-04-22 08:46:30.544995	2026-04-29 10:28:49.290581	\N	144405	Não havia mais obstrução de papel 	16	\N	\N	\N	\N	\N
131	7	recarga	FECHADO	\N	\N	2026-04-27 13:24:01.751141	2026-04-29 10:32:47.724469	\N	96576	.	93	\N	\N	\N	\N	\N
134	1	recarga	FECHADO	\N	\N	2026-04-27 15:38:39.926564	2026-04-29 14:56:26.948732	\N	0	Pedido entregue	92	\N	\N	\N	\N	\N
136	3	recarga	FECHADO	\N	\N	2026-04-29 12:38:34.645402	2026-04-29 14:58:03.064375	\N	0	pedido entregue	92	\N	\N	\N	\N	\N
133	28	recarga	FECHADO	\N	\N	2026-04-27 15:07:52.026228	2026-04-29 14:59:51.748465	\N	0	pedido entregue	92	\N	\N	\N	\N	\N
132	8	recarga	FECHADO	\N	\N	2026-04-27 14:56:08.720197	2026-04-29 15:00:33.52325	\N	0	pedido entregue	92	\N	\N	\N	\N	\N
124	9	recarga	FECHADO	\N	\N	2026-04-15 08:12:04.379849	2026-04-29 15:01:03.090139	\N	0	pedido entregue	92	\N	\N	\N	\N	\N
123	36	recarga	FECHADO	\N	\N	2026-04-14 16:55:39.081542	2026-04-29 15:01:44.59954	\N	0	pedido entregue	92	\N	\N	\N	\N	\N
115	32	recarga	FECHADO	\N	\N	2026-04-10 12:48:16.94649	2026-04-29 15:02:49.211657	\N	0	pedido entregue	92	\N	\N	\N	\N	\N
107	35	recarga	FECHADO	\N	\N	2026-04-08 15:40:36.898938	2026-04-29 15:04:11.203708	\N	0	pedido entregue	92	\N	\N	\N	\N	\N
103	13	recarga	FECHADO	\N	\N	2026-04-07 16:28:34.166314	2026-04-29 15:04:51.874706	\N	0	pedido entregue	92	\N	\N	\N	\N	\N
91	46	recarga	FECHADO	\N	\N	2026-03-30 17:50:45.328299	2026-04-29 15:05:37.787293	\N	0	pedido entregue	92	\N	\N	\N	\N	\N
119	5	manutencao	FECHADO	Outros - Ver observações	Peça da gaveta de folhas quebrada	2026-04-13 13:12:58.812773	2026-04-30 08:26:01.22522	\N	76351	Peça da bandeja quebrada, será feito o pedido de uma bandeja nova, impressora funcionando perfeitamente 	16	\N	\N	\N	\N	\N
121	33	manutencao	FECHADO	Está amassando papel		2026-04-14 08:57:23.776665	2026-05-04 08:17:37.448145	\N	80978	Pedaço de papel na parte interna da máquina impedia a mesma de funcionar, tonner tbm foi trocado	16	\N	\N	\N	\N	\N
140	51	recarga	FECHADO	\N	\N	2026-05-04 13:35:15.520829	2026-05-06 10:05:37.728677	\N	27313	Troca de tonner 	16	\N	\N	\N	\N	\N
139	10	recarga	FECHADO	\N	\N	2026-05-04 12:28:29.677065	2026-05-06 10:05:55.336766	\N	19893	Troca de tonner 	16	\N	\N	\N	\N	\N
137	23	recarga	FECHADO	\N	\N	2026-04-30 19:29:02.104272	2026-05-14 08:08:45.342965	\N	13751	Reconexão da máquina nos computadores da direção 	16	\N	\N	\N	\N	\N
110	47	recarga	FECHADO	\N	\N	2026-04-09 10:46:09.83013	2026-06-01 13:05:10.132264	\N	1605	Troca de tonner 	16	\N	\N	\N	\N	\N
79	57	manutencao	FECHADO	Outros - Ver observações	Na hora de imprimir o documento sai sem a formatação, apenas o texto corrido.	2026-03-23 15:51:00.833975	2026-03-26 08:05:07.764244	\N	82166	Manutenção, instalação de driver nos computadores 	16	\N	\N	\N	\N	\N
102	57	recarga	FECHADO	\N	\N	2026-04-06 21:52:10.970359	2026-04-09 15:12:19.738801	\N	93238	TOTAL GERAL (IMPRESSOES EQUIVALENTES)	93	\N	\N	\N	\N	\N
325	57	recarga	FECHADO	\N	\N	2026-10-13 16:17:40.388538	2026-10-14 11:49:59.077804	\N	1966445	Troca do tonner 	100	\N	\N	\N	\N	\N
138	27	recarga	FECHADO	\N	\N	2026-05-03 23:47:26.077246	2026-05-05 19:07:10.004381	\N	38469	Troca de tonner 	16	\N	\N	\N	\N	\N
141	19	recarga	FECHADO	\N	\N	2026-05-04 16:14:57.336753	2026-05-07 08:31:29.204249	\N	99185	Trica de tomner	16	\N	\N	\N	\N	\N
125	6	manutencao	FECHADO	Outros - Ver observações	Uma peça da bandeja do papel está quebrada. Tem mola solta. A impressora não consegue puxar o papel. Conclusão: Estamos sem impressora.	2026-04-16 11:34:47.450622	2026-05-11 08:12:37.233046	\N	66131	Pedido de bandeja feito, aguardando a chegada 	16	\N	\N	\N	\N	\N
144	16	recarga	FECHADO	\N	\N	2026-05-11 08:50:37.169823	2026-05-13 08:09:04.279452	\N	12181	Somente a cor amarela 	16	\N	\N	\N	\N	\N
145	49	recarga	FECHADO	\N	\N	2026-05-11 08:50:50.506491	2026-05-13 08:09:35.3575	\N	54515	Troca de tonner 	16	\N	\N	\N	\N	\N
148	5	recarga	FECHADO	\N	\N	2026-05-11 18:46:46.145446	2026-05-13 08:09:52.435181	\N	79898	Troca de tonner 	16	\N	\N	\N	\N	\N
150	21	manutencao	FECHADO	Outros - Ver observações	Não está imprimindo, o computador não reconhece.	2026-05-12 10:05:35.136419	2026-05-13 09:45:27.068077	\N	1030	Manutenção 	16	\N	\N	\N	\N	\N
152	21	recarga	FECHADO	\N	\N	2026-05-13 10:09:17.400886	2026-05-14 08:09:24.707621	\N	1030	Reconexão com os computadores da rede 	16	\N	\N	\N	\N	\N
146	6	manutencao	FECHADO	Não puxa o papel		2026-05-11 10:26:54.082915	2026-05-15 08:08:35.047693	\N	66166	Pedido de bandeja nova para troca da atual que se encontra quebrada 	16	\N	\N	\N	\N	\N
154	30	recarga	FECHADO	\N	\N	2026-05-15 08:05:21.04131	2026-05-15 10:00:05.628678	\N	70104	Trica de tonner 	16	\N	\N	\N	\N	\N
155	52	recarga	FECHADO	\N	\N	2026-05-15 08:05:23.219405	2026-05-15 10:05:25.946227	\N	13754	Troca de tonner 	16	\N	\N	\N	\N	\N
156	24	recarga	FECHADO	\N	\N	2026-05-19 13:47:42.801111	2026-05-22 08:51:55.263487	\N	80436	Troca de tonner 	16	\N	\N	\N	\N	\N
157	26	recarga	FECHADO	\N	\N	2026-05-20 09:06:55.381863	2026-05-22 08:52:12.982668	\N	62083	Troca de tonner 	16	\N	\N	\N	\N	\N
160	7	recarga	FECHADO	\N	\N	2026-05-21 09:36:37.563335	2026-05-25 09:04:06.053387	\N	99755	Troca de tonner	16	\N	\N	\N	\N	\N
162	14	recarga	FECHADO	\N	\N	2026-05-22 09:03:43.93857	2026-05-26 08:01:29.166276	\N	23285	Troca de tonner 	16	\N	\N	\N	\N	\N
164	10	recarga	FECHADO	\N	\N	2026-05-25 11:02:16.380724	2026-05-26 08:42:58.576695	\N	22675	Troca de tonner 	16	\N	\N	\N	\N	\N
163	20	recarga	FECHADO	\N	\N	2026-05-25 09:57:00.292575	2026-05-26 08:54:06.852055	\N	49148	Troca de tonner 	16	\N	\N	\N	\N	\N
142	3	recarga	FECHADO	\N	\N	2026-05-07 10:30:10.443523	2026-06-01 13:04:15.494189	\N	1737	Troca de tonner 	16	\N	\N	\N	\N	\N
143	32	recarga	FECHADO	\N	\N	2026-05-07 13:21:05.690553	2026-06-01 13:04:46.731945	\N	16598	Troca de tonner 	16	\N	\N	\N	\N	\N
153	13	recarga	FECHADO	\N	\N	2026-05-14 10:23:52.718457	2026-06-01 13:05:41.606409	\N	6633	Troca de tonner	16	\N	\N	\N	\N	\N
161	6	manutencao	FECHADO	Não puxa o papel		2026-05-21 15:36:01.111811	2026-06-01 13:06:04.801336	\N	1272	Troca de máquina 	16	\N	\N	\N	\N	\N
165	35	recarga	FECHADO	\N	\N	2026-05-27 09:23:57.271424	2026-06-01 13:07:05.145855	\N	5860	Troca de tonner 	16	\N	\N	\N	\N	\N
166	29	recarga	FECHADO	\N	\N	2026-05-27 14:28:30.655622	2026-06-01 13:07:32.900909	\N	73506	Troca de tonner 	16	\N	\N	\N	\N	\N
168	35	manutencao	FECHADO	Está amassando papel		2026-06-01 11:01:52.226903	2026-06-02 08:07:47.530988	\N	5860	Troca de toner e manutenção preventiva 	96	\N	\N	\N	\N	\N
151	43	recarga	FECHADO	\N	\N	2026-05-12 11:11:45.972513	2026-06-02 14:46:52.602047	\N	10700	Troca do tonner 	100	\N	\N	\N	\N	\N
169	18	manutencao	FECHADO	Outros - Ver observações	Não está imprimindo 	2026-06-02 14:00:02.463517	2026-06-03 10:23:53.882266	\N	94257	Troca de tonner e manutenção 	16	\N	\N	\N	\N	\N
170	15	recarga	FECHADO	\N	\N	2026-06-03 09:08:11.044101	2026-06-03 12:06:16.140702	\N	72253	Recarga 	16	\N	\N	\N	\N	\N
171	6	manutencao	FECHADO	Outros - Ver observações	A impressora nova que chegou segunda dia 01/06 está travando no momento de frente verso.	2026-06-03 09:46:05.318325	2026-06-03 14:03:24.046107	\N	1752	Reconfiguração de rede 	100	\N	\N	\N	\N	\N
175	56	manutencao	FECHADO	Outros - Ver observações	Configurar nos computadores da escola.\nReceber documento via wi-fi 	2026-06-08 11:55:53.047979	2026-06-08 14:43:43.682842	\N	18703	Troca do tonner 	100	\N	\N	\N	\N	\N
172	56	recarga	FECHADO	\N	\N	2026-06-08 10:15:02.032082	2026-06-08 14:44:05.484128	\N	18703	Troca do tonner 	100	\N	\N	\N	\N	\N
174	5	recarga	FECHADO	\N	\N	2026-06-08 10:38:03.546481	2026-06-08 15:07:25.576719	\N	87903	Troca do tonner \n	100	\N	\N	\N	\N	\N
173	6	manutencao	FECHADO	Outros - Ver observações	A impressora ainda está cortando as imagens, texto em uma das pontas	2026-06-08 10:31:55.767494	2026-06-08 16:51:37.908463	\N	1842	Problemas na impressão\n	100	\N	\N	\N	\N	\N
167	34	recarga	FECHADO	\N	\N	2026-06-01 08:49:00.393033	2026-06-09 10:27:18.348959	\N	12016	Troca do tonner 	100	\N	\N	\N	\N	\N
149	25	recarga	FECHADO	\N	\N	2026-05-12 08:46:24.728515	2026-06-09 10:29:29.012119	\N	1601	Troca do tonner 	100	\N	\N	\N	\N	\N
147	57	recarga	FECHADO	\N	\N	2026-05-11 10:37:31.417527	2026-05-14 08:09:01.987315	\N	112095	Troca de tonner 	16	\N	\N	\N	\N	\N
178	8	recarga	FECHADO	\N	\N	2026-06-08 17:30:46.749525	2026-06-09 12:15:39.185921	\N	86254	Troca do tonner 	100	\N	\N	\N	\N	\N
179	57	recarga	FECHADO	\N	\N	2026-06-08 20:38:32.532829	2026-06-09 12:16:56.021846	\N	10226	Troca do tonner 	100	\N	\N	\N	\N	\N
158	42	recarga	FECHADO	\N	\N	2026-05-20 10:33:27.324893	2026-06-09 15:36:46.870786	\N	19658	Troca do tonner 	100	\N	\N	\N	\N	\N
159	4	recarga	FECHADO	\N	\N	2026-05-20 14:18:49.493225	2026-06-09 16:24:17.631955	\N	268513	Troca do tonner 	100	\N	\N	\N	\N	\N
184	10	recarga	FECHADO	\N	\N	2026-06-09 14:53:11.153566	2026-06-10 08:50:47.790001	\N	78521	Troca do tonner 	100	\N	\N	\N	\N	\N
177	11	recarga	FECHADO	\N	\N	2026-06-08 16:19:19.336414	2026-06-10 09:19:19.494971	\N	25365	Troca do tonner 	100	\N	\N	\N	\N	\N
183	19	recarga	FECHADO	\N	\N	2026-06-09 14:27:50.143988	2026-06-10 09:59:32.836522	\N	106241	Troca do tonner 	100	\N	\N	\N	\N	\N
180	18	manutencao	FECHADO	Outros - Ver observações	Não reconhece o computador para imprimir \n\n	2026-06-09 08:23:16.235384	2026-06-10 12:33:12.278494	\N	95121	Reconfiguração de rede 	100	\N	\N	\N	\N	\N
185	51	recarga	FECHADO	\N	\N	2026-06-09 17:23:34.739669	2026-06-10 12:33:50.595597	\N	39131	Troca do tonner 	100	\N	\N	\N	\N	\N
186	21	recarga	FECHADO	\N	\N	2026-06-09 17:23:54.270643	2026-06-10 12:34:34.212527	\N	2893	Troca do tonner 	100	\N	\N	\N	\N	\N
182	53	recarga	FECHADO	\N	\N	2026-06-09 10:16:39.296723	2026-06-10 17:44:57.543045	\N	5631	Troca do tonner 	100	\N	\N	\N	\N	\N
181	7	recarga	FECHADO	\N	\N	2026-06-09 08:56:16.795911	2026-06-10 17:46:42.890705	\N	103758	Troca do tonner 	100	\N	\N	\N	\N	\N
188	9	recarga	FECHADO	\N	\N	2026-06-10 15:00:51.376987	2026-06-10 22:50:12.504201	\N	34331	Troca do tonner 	100	\N	\N	\N	\N	\N
176	13	manutencao	FECHADO	Outros - Ver observações	Não está imprimindo pela bandeja de cima, está fazendo muito barulho, desligando sozinha e só liga na terceira ou quarta tentativa.	2026-06-08 14:27:18.389691	2026-06-11 08:06:16.500622	\N	67076	Troca solicitada	100	\N	\N	\N	\N	\N
190	33	recarga	FECHADO	\N	\N	2026-06-10 16:45:00.074548	2026-06-11 10:27:45.605264	\N	85862	Troca do tonner 	100	\N	\N	\N	\N	\N
189	16	recarga	FECHADO	\N	\N	2026-06-10 15:05:33.725264	2026-06-11 10:28:40.735042	\N	123566	Troca do tonner 	100	\N	\N	\N	\N	\N
193	28	manutencao	FECHADO	Outros - Ver observações	As vezes n puxa o papel, sai folhas em branco e com marcas.	2026-06-11 09:31:46.313412	2026-06-11 12:13:01.03429	\N	31104	Manutenção 	100	\N	\N	\N	\N	\N
191	46	recarga	FECHADO	\N	\N	2026-06-10 23:16:01.358169	2026-06-11 16:06:19.484543	\N	88973	Troca do tonner e reconfiguração de rede 	100	\N	\N	\N	\N	\N
192	46	manutencao	FECHADO	Outros - Ver observações	Não está conseguindo ser conectada a rede da escola.	2026-06-10 23:18:10.363931	2026-06-11 16:06:48.519293	\N	88973	Troca do tonner e reconfiguração de rede 	100	\N	\N	\N	\N	\N
195	26	recarga	FECHADO	\N	\N	2026-06-15 08:27:03.329267	2026-06-15 12:05:25.595362	\N	64359	Troca do tonner 	100	\N	\N	\N	\N	\N
196	32	manutencao	FECHADO	Outros - Ver observações	Papel preso	2026-06-15 11:49:32.753124	2026-06-16 08:11:34.855429	\N	45382	Máquina com atolamento interno, chamado foi aberto para outro técnico vim dar assistência ou fazer a troca da máquina.	100	\N	\N	\N	\N	\N
197	27	recarga	FECHADO	\N	\N	2026-06-16 15:36:09.673981	2026-06-16 16:30:51.15219	\N	42403	Troca do tonner 	100	\N	\N	\N	\N	\N
194	36	recarga	FECHADO	\N	\N	2026-06-11 12:00:39.414134	2026-07-21 14:23:33.832018	\N	78268	Troca do tonner 	100	\N	\N	\N	\N	\N
187	25	recarga	FECHADO	\N	\N	2026-06-10 10:23:59.693648	2026-07-23 08:26:31.034083	\N	44973	Troca do tonner 	100	\N	\N	\N	\N	\N
198	21	manutencao	FECHADO	Outros - Ver observações	Houve remanejamento de mobília da secretaria e com essa movimentação a impressora perdeu o contato via cabo para impressão. Precisamos de manutenção.\n\n	2026-06-18 14:31:17.856386	2026-06-19 09:24:01.476371	\N	3221	Reconfiguração de rede 	100	\N	\N	\N	\N	\N
199	30	recarga	FECHADO	\N	\N	2026-06-18 14:39:06.921931	2026-06-19 10:11:14.236362	\N	74384	Troca do tonner 	100	\N	\N	\N	\N	\N
200	14	recarga	FECHADO	\N	\N	2026-06-19 08:54:38.922934	2026-06-19 14:01:57.829107	\N	23750	Troca do tonner 	100	\N	\N	\N	\N	\N
203	24	recarga	FECHADO	\N	\N	2026-06-19 12:12:24.259782	2026-06-19 15:24:22.754091	\N	84459	Troca do tonner 	100	\N	\N	\N	\N	\N
201	6	recarga	FECHADO	\N	\N	2026-06-19 09:24:29.796574	2026-06-19 15:24:42.287535	\N	4647	Troca do tonner 	100	\N	\N	\N	\N	\N
202	6	manutencao	FECHADO	Outros - Ver observações	A impreessora ainda não está configurada devidamente, está dando problema no momento de pedir frente e verso.	2026-06-19 09:25:59.251049	2026-06-19 15:25:02.882598	\N	4647	Ajustes 	100	\N	\N	\N	\N	\N
204	10	recarga	FECHADO	\N	\N	2026-06-22 15:55:56.734161	2026-06-23 08:56:26.152893	\N	90095	Troca do tonner 	100	\N	\N	\N	\N	\N
205	35	recarga	FECHADO	\N	\N	2026-06-22 17:58:05.520193	2026-06-23 10:58:32.534338	\N	59006	Troca do tonner 	100	\N	\N	\N	\N	\N
208	20	recarga	FECHADO	\N	\N	2026-06-24 08:52:09.117022	2026-06-24 10:09:33.106705	\N	51012	Troca do tonner 	100	\N	\N	\N	\N	\N
209	1	manutencao	FECHADO	Impressão com falhas		2026-06-26 12:15:10.504649	2026-06-26 14:25:16.617302	\N	39538	Falha na impressão 	100	\N	\N	\N	\N	\N
212	7	recarga	FECHADO	\N	\N	2026-07-01 12:55:12.739017	2026-07-01 18:04:17.956971	\N	107965	Troca do tonner 	100	\N	\N	\N	\N	\N
213	8	manutencao	FECHADO	Outros - Ver observações	Impressão saindo totalmente preta.	2026-07-02 11:45:08.726206	2026-07-02 18:39:04.484215	\N	141849	Troca do tonner 	100	\N	\N	\N	\N	\N
211	32	manutencao	FECHADO	Outros - Ver observações	Nossa impressora está parada, segundo os técnicos é necessário a troca da máquina. \nEstamos em final de semestre precisando imprimir provas e documentos da secretaria. \nUrgência por favor 	2026-07-01 05:33:00.382513	2026-07-03 10:47:52.780583	\N	180144	Troca da fusão 	100	\N	\N	\N	\N	\N
215	15	recarga	FECHADO	\N	\N	2026-07-03 09:37:58.60218	2026-07-03 12:55:49.26636	\N	73913	Troca do tonner 	100	\N	\N	\N	\N	\N
214	18	manutencao	FECHADO	Outros - Ver observações	Acabou o toner 	2026-07-02 13:02:48.502487	2026-07-03 12:57:25.612727	\N	98181	Troca do tonner 	100	\N	\N	\N	\N	\N
217	17	recarga	FECHADO	\N	\N	2026-07-06 08:43:25.77378	2026-07-06 10:04:07.748087	\N	76893	Troca do tonner 	100	\N	\N	\N	\N	\N
218	49	recarga	FECHADO	\N	\N	2026-07-08 09:23:01.896922	2026-07-08 14:03:15.177616	\N	758374	Troca do tonner 	100	\N	\N	\N	\N	\N
219	31	manutencao	FECHADO	Outros - Ver observações	NÃO RECONHECE A REDE	2026-07-10 14:39:03.769234	2026-07-13 14:32:43.391831	\N	116063	Configuração de rede 	100	\N	\N	\N	\N	\N
221	21	recarga	FECHADO	\N	\N	2026-07-15 09:49:36.270514	2026-07-17 07:13:46.200566	\N	3403	Troca do tonner 	100	\N	\N	\N	\N	\N
210	16	recarga	FECHADO	\N	\N	2026-06-30 13:57:13.397088	2026-07-21 16:29:22.539842	\N	45470	Troca do tonner 	100	\N	\N	\N	\N	\N
207	2	recarga	FECHADO	\N	\N	2026-06-24 07:52:21.306591	2026-07-21 16:30:13.898101	\N	127606	Troca do tonner 	100	\N	\N	\N	\N	\N
206	11	recarga	FECHADO	\N	\N	2026-06-23 15:23:10.114371	2026-07-22 09:22:16.004767	\N	26695	Troca do tonner 	100	\N	\N	\N	\N	\N
216	32	recarga	FECHADO	\N	\N	2026-07-03 13:04:30.492228	2026-07-22 10:21:30.199	\N	180214	Troca do tonner 	100	\N	\N	\N	\N	\N
220	47	recarga	FECHADO	\N	\N	2026-07-13 13:34:55.196829	2026-07-23 08:27:15.910877	\N	17343	Troca do tonner 	100	\N	\N	\N	\N	\N
222	33	recarga	FECHADO	\N	\N	2026-08-03 09:02:18.935408	2026-08-04 09:53:48.879	\N	89943	Troca do tonner 	100	\N	\N	\N	\N	\N
223	24	recarga	FECHADO	\N	\N	2026-08-03 09:33:04.945705	2026-08-04 09:54:03.476909	\N	87791	Troca do tonner 	100	\N	\N	\N	\N	\N
226	27	recarga	FECHADO	\N	\N	2026-08-04 10:36:56.426393	2026-08-04 15:05:13.370197	\N	44799	Troca do tonner 	100	\N	\N	\N	\N	\N
224	20	recarga	FECHADO	\N	\N	2026-08-04 08:55:22.025376	2026-08-04 15:05:36.728898	\N	53826	Troca do tonner 	100	\N	\N	\N	\N	\N
228	10	recarga	FECHADO	\N	\N	2026-08-04 15:20:43.706628	2026-08-05 08:53:25.867152	\N	89628	Troca do tonner 	100	\N	\N	\N	\N	\N
225	36	recarga	FECHADO	\N	\N	2026-08-04 09:59:15.008544	2026-08-05 15:26:09.675849	\N	78888	Tonner cheio! 	100	\N	\N	\N	\N	\N
227	3	recarga	FECHADO	\N	\N	2026-08-04 11:27:33.678583	2026-08-05 15:27:08.353287	\N	27300	Troca do tonner 	100	\N	\N	\N	\N	\N
229	39	recarga	FECHADO	\N	\N	2026-08-06 08:42:05.994779	2026-08-10 10:35:41.007404	\N	6760	Troca do tonner 	100	\N	\N	\N	\N	\N
230	46	recarga	FECHADO	\N	\N	2026-08-06 15:59:39.789447	2026-08-10 16:34:09.698994	\N	89623	Troca do tonner 	100	\N	\N	\N	\N	\N
231	6	recarga	FECHADO	\N	\N	2026-08-10 14:31:16.133512	2026-08-11 09:43:42.198111	\N	9366	Troca do tonner 	100	\N	\N	\N	\N	\N
234	29	recarga	FECHADO	\N	\N	2026-08-11 10:55:16.060295	2026-08-11 14:16:24.931149	\N	79984	Troca do tonner 	100	\N	\N	\N	\N	\N
232	25	recarga	FECHADO	\N	\N	2026-08-11 09:28:33.0952	2026-08-12 13:23:40.081219	\N	45053	Troca do tonner 	100	\N	\N	\N	\N	\N
233	39	manutencao	FECHADO	Outros - Ver observações	Não conseguimos conectar à rede 	2026-08-11 09:54:32.308576	2026-08-12 13:24:03.260817	\N	7310	Troca do tonner 	100	\N	\N	\N	\N	\N
235	13	recarga	FECHADO	\N	\N	2026-08-12 09:22:50.70691	2026-08-14 08:14:34.919168	\N	1190	Troca do tonner 	100	\N	\N	\N	\N	\N
236	23	recarga	FECHADO	\N	\N	2026-08-13 06:26:25.523811	2026-08-14 08:15:46.927261	\N	151757	Troca do tonner 	100	\N	\N	\N	\N	\N
237	7	recarga	FECHADO	\N	\N	2026-08-13 10:30:49.193201	2026-08-14 09:01:21.155896	\N	112306	Troca do tonner 	100	\N	\N	\N	\N	\N
238	19	recarga	FECHADO	\N	\N	2026-08-13 13:44:10.238952	2026-08-14 10:28:05.032206	\N	111334	Troca do tonner 	100	\N	\N	\N	\N	\N
239	2	recarga	FECHADO	\N	\N	2026-08-17 11:04:59.300385	2026-08-18 08:14:56.824383	\N	49380	Troca do tonner 	100	\N	\N	\N	\N	\N
240	8	recarga	FECHADO	\N	\N	2026-08-17 11:38:21.800865	2026-08-18 08:16:11.51213	\N	151000	Troca do tonner 	100	\N	\N	\N	\N	\N
241	5	recarga	FECHADO	\N	\N	2026-08-19 06:42:38.823183	2026-08-19 13:34:19.768422	\N	95795	Troca do tonner 	100	\N	\N	\N	\N	\N
243	46	manutencao	FECHADO	Impressão com falhas		2026-08-20 11:23:24.420867	2026-08-20 14:07:04.929951	\N	89873	Troca do tonner 	100	\N	\N	\N	\N	\N
242	39	recarga	FECHADO	\N	\N	2026-08-20 09:38:30.984226	2026-08-24 15:04:37.161675	\N	7970	Troca do tonner 	100	\N	\N	\N	\N	\N
244	2	manutencao	FECHADO	Outros - Ver observações	Está dando obstrução de papel, porém abrimos e não vimos nada	2026-08-24 15:25:16.638385	2026-08-25 09:58:46.022054	\N	54430	Atolamento 	100	\N	\N	\N	\N	\N
245	5	manutencao	FECHADO	Está amassando papel		2026-08-25 08:14:59.751787	2026-08-25 14:27:10.877617	\N	96672	Manutenção 	100	\N	\N	\N	\N	\N
246	36	recarga	FECHADO	\N	\N	2026-08-25 10:38:36.012265	2026-08-25 14:27:52.670648	\N	84138	Troca do tonner 	100	\N	\N	\N	\N	\N
247	48	recarga	FECHADO	\N	\N	2026-08-25 10:50:50.437675	2026-08-25 15:25:57.289177	\N	653290	Troca do tonner 	100	\N	\N	\N	\N	\N
248	30	recarga	FECHADO	\N	\N	2026-08-25 11:54:44.459134	2026-08-25 15:27:03.559147	\N	79347	Troca do tonner 	100	\N	\N	\N	\N	\N
249	1	recarga	FECHADO	\N	\N	2026-08-26 09:31:18.872584	2026-08-26 10:47:07.609209	\N	43508	Troca do tonner 	100	\N	\N	\N	\N	\N
251	4	recarga	FECHADO	\N	\N	2026-08-26 14:08:12.823668	2026-08-27 10:37:16.356314	\N	281881	Troca do tonner 	100	\N	\N	\N	\N	\N
250	31	recarga	FECHADO	\N	\N	2026-08-26 11:33:57.600133	2026-08-27 10:37:35.232648	\N	121005	Troca do tonner 	100	\N	\N	\N	\N	\N
252	32	recarga	FECHADO	\N	\N	2026-08-27 14:02:36.445093	2026-08-28 11:06:51.408219	\N	188424	Troca do tonner 	100	\N	\N	\N	\N	\N
253	18	recarga	FECHADO	\N	\N	2026-08-28 08:28:12.335467	2026-08-28 11:07:10.081515	\N	155898	Troca do tonner 	100	\N	\N	\N	\N	\N
254	34	recarga	FECHADO	\N	\N	2026-08-31 07:49:57.321867	2026-08-31 09:50:22.823585	\N	63850	Troca do tonner 	100	\N	\N	\N	\N	\N
255	16	recarga	FECHADO	\N	\N	2026-08-31 11:37:24.159677	2026-09-01 08:15:55.895207	\N	135366	Troca do tonner 	100	\N	\N	\N	\N	\N
256	29	recarga	FECHADO	\N	\N	2026-09-01 09:03:38.437967	2026-09-01 13:54:22.961374	\N	83268	Troca do tonner 	100	\N	\N	\N	\N	\N
257	24	manutencao	FECHADO	Outros - Ver observações	Copia saindo em branco	2026-09-01 11:46:41.354657	2026-09-02 09:59:19.97939	\N	90560	Ajustes 	100	\N	\N	\N	\N	\N
258	17	recarga	FECHADO	\N	\N	2026-09-01 14:56:01.753958	2026-09-02 11:03:49.144055	\N	81288	Troca do tonner 	100	\N	\N	\N	\N	\N
262	23	recarga	FECHADO	\N	\N	2026-09-02 21:03:01.913963	2026-09-03 09:13:28.218934	\N	151787	Troca do Tonner	100	\N	\N	\N	\N	\N
263	57	recarga	FECHADO	\N	\N	2026-09-02 21:05:30.029122	2026-09-03 09:13:51.226016	\N	150407	Troca do tonner 	100	\N	\N	\N	\N	\N
259	53	recarga	FECHADO	\N	\N	2026-09-02 09:55:42.149608	2026-09-03 09:14:30.534046	\N	1517926	Troca do tonner 	100	\N	\N	\N	\N	\N
261	1	manutencao	FECHADO	Outros - Ver observações	Impressora não está imprimindo desde ontem.	2026-09-02 14:13:13.314041	2026-09-03 10:28:54.394931	\N	43988	Configuração de rede 	100	\N	\N	\N	\N	\N
260	5	manutencao	FECHADO	Outros - Ver observações	Agarrando folhas e quando libera vem varias ao mesmo tempo.	2026-09-02 12:26:43.480856	2026-09-03 15:17:05.446855	\N	98472	Atolamento 	100	\N	\N	\N	\N	\N
264	33	recarga	FECHADO	\N	\N	2026-09-03 09:43:20.500385	2026-09-04 08:35:01.441746	\N	95569	Troca do tonner 	100	\N	\N	\N	\N	\N
266	50	recarga	FECHADO	\N	\N	2026-09-03 16:00:29.232774	2026-09-04 10:04:57.51379	\N	1819010	Troca do tonner 	100	\N	\N	\N	\N	\N
267	9	recarga	FECHADO	\N	\N	2026-09-04 08:30:43.860943	2026-09-04 10:05:24.976374	\N	42877	Troca do tonner 	100	\N	\N	\N	\N	\N
265	7	recarga	FECHADO	\N	\N	2026-09-03 13:53:20.354783	2026-09-04 15:32:08.101536	\N	116444	Troca do tonner 	100	\N	\N	\N	\N	\N
268	31	manutencao	FECHADO	Não puxa o papel		2026-09-04 10:35:45.843962	2026-09-08 09:05:44.178233	\N	121989	Atolamento 	100	\N	\N	\N	\N	\N
270	20	recarga	FECHADO	\N	\N	2026-09-08 14:00:54.333935	2026-09-09 08:50:52.717565	\N	56435	Troca do tonner 	100	\N	\N	\N	\N	\N
269	36	recarga	FECHADO	\N	\N	2026-09-08 11:21:34.067065	2026-09-09 09:12:13.238906	\N	86528	Troca do tonner 	100	\N	\N	\N	\N	\N
272	6	recarga	FECHADO	\N	\N	2026-09-09 11:52:27.340916	2026-09-09 16:23:25.263598	\N	14062	troca do tonner 	100	\N	\N	\N	\N	\N
273	51	recarga	FECHADO	\N	\N	2026-09-09 13:25:35.871994	2026-09-09 16:24:08.344111	\N	4920	troca do tonner 	100	\N	\N	\N	\N	\N
274	21	recarga	FECHADO	\N	\N	2026-09-09 13:25:40.448529	2026-09-09 16:24:32.558724	\N	680610	troca do tonner 	100	\N	\N	\N	\N	\N
275	26	recarga	FECHADO	\N	\N	2026-09-09 15:54:15.344034	2026-09-10 10:07:39.433054	\N	67130	troca do tonner 	100	\N	\N	\N	\N	\N
276	11	manutencao	FECHADO	Impressão com falhas		2026-09-10 09:44:54.716755	2026-09-10 14:11:02.800596	\N	28035	Troca do tonner 	100	\N	\N	\N	\N	\N
271	39	recarga	FECHADO	\N	\N	2026-09-09 09:31:25.027315	2026-09-10 14:25:09.458343	\N	8210	Troca do tonner 	100	\N	\N	\N	\N	\N
279	6	manutencao	FECHADO	Outros - Ver observações	Já vieram em outra ocasião, mas não foi resolvido, quando tira xerox frente e verso não sai configurada devidamente, uma das margens fica faltando letras...	2026-09-10 11:56:51.276501	2026-09-10 14:43:03.909842	\N	15810	Manutenção 	100	\N	\N	\N	\N	\N
278	16	recarga	FECHADO	\N	\N	2026-09-10 11:47:25.561824	2026-09-10 15:01:30.458145	\N	136456	Troca do tonner \nAzul e magenta 	100	\N	\N	\N	\N	\N
282	13	recarga	FECHADO	\N	\N	2026-09-10 16:54:59.599764	2026-09-11 09:15:22.048102	\N	10210	Troca do tonner 	100	\N	\N	\N	\N	\N
280	32	recarga	FECHADO	\N	\N	2026-09-10 13:16:55.104627	2026-09-11 12:06:25.543441	\N	202404	Troca do tonner 	100	\N	\N	\N	\N	\N
277	47	recarga	FECHADO	\N	\N	2026-09-10 11:32:30.849597	2026-09-14 08:16:40.181333	\N	18283	Troca do tonner 	100	\N	\N	\N	\N	\N
281	35	recarga	FECHADO	\N	\N	2026-09-10 14:03:24.436383	2026-09-14 08:17:21.079516	\N	59926	Troca do tonner 	100	\N	\N	\N	\N	\N
285	15	recarga	FECHADO	\N	\N	2026-09-11 16:00:53.458711	2026-09-14 10:58:29.463552	\N	75996	Troca do tonner 	100	\N	\N	\N	\N	\N
283	8	recarga	FECHADO	\N	\N	2026-09-11 10:29:10.32193	2026-09-14 10:58:50.494504	\N	159284	Troca do tonner 	100	\N	\N	\N	\N	\N
284	49	recarga	FECHADO	\N	\N	2026-09-11 14:55:34.586763	2026-09-14 10:59:21.429183	\N	905468	Troca do tonner 	100	\N	\N	\N	\N	\N
286	27	recarga	FECHADO	\N	\N	2026-09-14 09:35:00.881939	2026-09-14 16:22:52.40932	\N	48229	Troca do tonner 	100	\N	\N	\N	\N	\N
287	27	manutencao	FECHADO	Impressão com falhas		2026-09-14 09:36:10.302699	2026-09-14 16:23:22.389878	\N	48229	Pouca tinta 	100	\N	\N	\N	\N	\N
288	2	recarga	FECHADO	\N	\N	2026-09-15 08:46:57.596595	2026-09-15 15:38:52.793134	\N	58635	Troca do tonner 	100	\N	\N	\N	\N	\N
289	53	recarga	FECHADO	\N	\N	2026-09-15 10:36:04.823156	2026-09-16 09:18:12.748227	\N	1665692	Troca do tonner 	100	\N	\N	\N	\N	\N
290	5	recarga	FECHADO	\N	\N	2026-09-15 12:27:32.478946	2026-09-16 14:51:13.48095	\N	102103	Troca do tonner 	100	\N	\N	\N	\N	\N
292	36	manutencao	FECHADO	Está amassando papel		2026-09-17 11:47:08.145492	2026-09-17 15:12:24.942569	\N	87828	atolamento 	100	\N	\N	\N	\N	\N
293	2	manutencao	FECHADO	Outros - Ver observações	Aparece obstrução de papel 	2026-09-18 08:24:46.744379	2026-09-18 12:52:13.426262	\N	58875	Atolamento	100	\N	\N	\N	\N	\N
291	34	manutencao	FECHADO	Está amassando papel		2026-09-17 10:18:10.091984	2026-09-18 14:57:56.590447	\N	66130	troca do tonner	100	\N	\N	\N	\N	\N
294	19	recarga	FECHADO	\N	\N	2026-09-18 13:29:11.664889	2026-09-21 14:48:21.623566	\N	114303	troca do tonner 	100	\N	\N	\N	\N	\N
295	4	recarga	FECHADO	\N	\N	2026-09-21 09:28:22.765824	2026-09-21 14:48:50.931876	\N	294431	troca do tonner 	100	\N	\N	\N	\N	\N
296	7	recarga	FECHADO	\N	\N	2026-09-22 15:50:44.730018	2026-09-23 14:53:05.401462	\N	120488	Troca do tonner 	100	\N	\N	\N	\N	\N
297	25	recarga	FECHADO	\N	\N	2026-09-23 08:12:34.275092	2026-09-23 14:54:22.53123	\N	46873	Troca do tonner 	100	\N	\N	\N	\N	\N
300	14	recarga	FECHADO	\N	\N	2026-09-24 16:40:49.534805	2026-09-25 12:36:42.449979	\N	24810	troca do tonner 	100	\N	\N	\N	\N	\N
299	10	recarga	FECHADO	\N	\N	2026-09-24 13:45:24.356106	2026-09-25 16:22:47.634617	\N	94704	troca do tonner 	100	\N	\N	\N	\N	\N
298	39	recarga	FECHADO	\N	\N	2026-09-24 13:45:19.313143	2026-09-25 16:23:29.27921	\N	8350	troca do tonner 	100	\N	\N	\N	\N	\N
301	3	recarga	FECHADO	\N	\N	2026-09-28 09:15:32.57112	2026-09-28 15:16:00.352676	\N	32910	troca do tonner 	100	\N	\N	\N	\N	\N
302	13	manutencao	FECHADO	Outros - Ver observações	Não  imprime ou seja ao solicitar o comando do computador  para impressora ela diz  que a configuração não  permite.	2026-09-28 12:24:05.670649	2026-09-28 15:16:54.352459	\N	11550	configuração de rede 	100	\N	\N	\N	\N	\N
305	46	recarga	FECHADO	\N	\N	2026-09-28 16:01:41.053198	2026-09-29 14:42:42.633053	\N	93773	troca do tonner magenta 	100	\N	\N	\N	\N	\N
303	36	recarga	FECHADO	\N	\N	2026-09-28 14:45:45.567648	2026-09-30 15:49:35.222277	\N	91858	troca do tonner 	100	\N	\N	\N	\N	\N
307	30	recarga	FECHADO	\N	\N	2026-10-01 08:30:09.950872	2026-10-01 09:46:17.593456	\N	83196	troca do tonner 	100	\N	\N	\N	\N	\N
306	34	recarga	FECHADO	\N	\N	2026-10-01 06:40:50.102065	2026-10-01 09:46:55.844314	\N	69350	troca do tonner 	100	\N	\N	\N	\N	\N
308	29	recarga	FECHADO	\N	\N	2026-10-01 08:39:35.261878	2026-10-01 13:48:41.224972	\N	86259	troca do tonner 	100	\N	\N	\N	\N	\N
309	34	manutencao	FECHADO	Não puxa o papel		2026-10-02 06:55:43.071587	2026-10-02 10:24:38.955039	\N	69360	atolamento \n	100	\N	\N	\N	\N	\N
304	46	manutencao	FECHADO	Outros - Ver observações	Impressora parece que desconfigurou. Não está imprimindo de alguns computadores e nem pelo celular.	2026-09-28 16:00:12.948572	2026-10-05 14:53:25.614031	\N	93803	configurações de rede 	100	\N	\N	\N	\N	\N
311	2	recarga	FECHADO	\N	\N	2026-10-05 15:55:49.768702	2026-10-06 13:23:10.874176	\N	62045	troca do tonner 	100	\N	\N	\N	\N	\N
310	6	recarga	FECHADO	\N	\N	2026-10-02 13:27:11.370126	2026-10-06 13:23:44.461611	\N	19587	troca do tonner 	100	\N	\N	\N	\N	\N
312	9	recarga	FECHADO	\N	\N	2026-10-07 08:22:16.587394	2026-10-07 11:06:28.394208	\N	52567	Troca do tonner 	100	\N	\N	\N	\N	\N
313	13	recarga	FECHADO	\N	\N	2026-10-07 09:22:43.745073	2026-10-07 11:07:14.388545	\N	15990	Troca do tonner 	100	\N	\N	\N	\N	\N
316	32	recarga	FECHADO	\N	\N	2026-10-07 16:58:45.271087	2026-10-08 10:43:37.309682	\N	229054	Troca do tonner 	100	\N	\N	\N	\N	\N
315	48	manutencao	FECHADO	Outros - Ver observações	Parou de imprimir 	2026-10-07 14:45:11.217768	2026-10-08 10:44:07.713672	\N	777580	Equipamento ok 	100	\N	\N	\N	\N	\N
314	4	manutencao	FECHADO	Outros - Ver observações	Parou de imprimir 	2026-10-07 14:44:49.863609	2026-10-08 10:45:57.104524	\N	303591	Problemas de rede 	100	\N	\N	\N	\N	\N
317	16	recarga	FECHADO	\N	\N	2026-10-08 08:42:45.811714	2026-10-08 13:50:34.601012	\N	141556	Troca do tonner 	100	\N	\N	\N	\N	\N
319	47	recarga	FECHADO	\N	\N	2026-10-08 08:58:06.553148	2026-10-09 10:47:15.812391	\N	1838	Troca do tonner 	100	\N	\N	\N	\N	\N
318	17	recarga	FECHADO	\N	\N	2026-10-08 08:51:01.41154	2026-10-13 08:29:55.662595	\N	86065	Troca do tonner 	100	\N	\N	\N	\N	\N
320	20	recarga	FECHADO	\N	\N	2026-10-09 12:05:10.599965	2026-10-13 09:41:58.366514	\N	58145	Troca do tonner 	100	\N	\N	\N	\N	\N
322	24	recarga	FECHADO	\N	\N	2026-10-13 12:12:00.734627	2026-10-14 11:48:08.505501	\N	136369	Troca do tonner 	100	\N	\N	\N	\N	\N
321	8	recarga	FECHADO	\N	\N	2026-10-13 11:11:47.238083	2026-10-14 11:47:32.742499	\N	167819	Troca do tonner 	100	\N	\N	\N	\N	\N
323	25	recarga	FECHADO	\N	\N	2026-10-13 12:12:07.843338	2026-10-14 11:48:45.232789	\N	50963	Troca do tonner 	100	\N	\N	\N	\N	\N
326	29	recarga	FECHADO	\N	\N	2026-10-20 09:14:39.78537	2026-10-20 14:54:16.944277	\N	87381	Troca do tonner 	100	\N	\N	\N	\N	\N
328	7	recarga	FECHADO	\N	\N	2026-10-20 16:13:01.38585	2026-10-21 09:50:42.05351	\N	124899	Troca do tonner 	100	\N	\N	\N	\N	\N
327	27	recarga	FECHADO	\N	\N	2026-10-20 15:56:58.606382	2026-10-21 09:51:13.06518	\N	52413	Troca do tonner 	100	\N	\N	\N	\N	\N
330	18	recarga	FECHADO	\N	\N	2026-10-21 13:46:37.768943	2026-10-22 10:08:24.193495	\N	167960	Troca do tonner 	100	\N	\N	\N	\N	\N
332	18	manutencao	FECHADO	Outros - Ver observações	Não conecta no Wi-Fi 	2026-10-21 14:36:03.4193	2026-10-22 10:08:42.266422	\N	167960	Configurações de rede 	100	\N	\N	\N	\N	\N
333	33	recarga	FECHADO	\N	\N	2026-10-21 16:39:46.873052	2026-10-22 11:48:02.514032	\N	100487	Troca do tonner 	100	\N	\N	\N	\N	\N
331	15	recarga	FECHADO	\N	\N	2026-10-21 14:03:55.236461	2026-10-22 11:48:45.671584	\N	77336	Troca do tonner 	100	\N	\N	\N	\N	\N
329	5	recarga	FECHADO	\N	\N	2026-10-21 08:41:14.992122	2026-10-22 15:10:57.714192	\N	105842	Troca do tonner 	100	\N	\N	\N	\N	\N
337	39	recarga	FECHADO	\N	\N	2026-10-22 13:25:28.900368	2026-10-23 09:14:48.94143	\N	8950	Troca do tonner 	100	\N	\N	\N	\N	\N
335	51	recarga	FECHADO	\N	\N	2026-10-22 09:13:31.802409	2026-10-23 11:42:28.842673	\N	860670	Troca do tonner 	100	\N	\N	\N	\N	\N
334	21	recarga	FECHADO	\N	\N	2026-10-22 09:13:26.910258	2026-10-23 11:45:04.462079	\N	5751	Troca do tonner 	100	\N	\N	\N	\N	\N
336	11	recarga	FECHADO	\N	\N	2026-10-22 12:00:22.294049	2026-10-23 11:46:09.970634	\N	28245	Troca do tonner 	100	\N	\N	\N	\N	\N
338	19	recarga	FECHADO	\N	\N	2026-10-23 08:14:03.109682	2026-10-27 10:09:51.892854	\N	117396	Troca do tonner 	100	\N	\N	\N	\N	\N
339	15	manutencao	FECHADO	Outros - Ver observações	Instalar 	2026-10-23 08:20:55.517491	2026-10-27 11:37:43.439784	\N	77370	Configuração de rede 	100	\N	\N	\N	\N	\N
340	18	manutencao	FECHADO	Outros - Ver observações	Não está conectando wifi	2026-10-27 09:50:26.287265	2026-10-28 10:09:35.418051	\N	168998	Configuração de rede 	100	\N	\N	\N	\N	\N
342	61	recarga	ABERTO	\N	\N	2026-10-28 10:55:24.204904	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
341	34	recarga	FECHADO	\N	\N	2026-10-27 13:10:03.490099	2026-10-28 11:51:43.929634	\N	75190	Troca do tonner 	100	\N	\N	\N	\N	\N
345	52	recarga	FECHADO	\N	\N	2026-10-28 13:26:55.162964	2026-10-29 09:27:53.402359	\N	396640	troca do tonner 	100	\N	\N	\N	\N	\N
343	1	recarga	FECHADO	\N	\N	2026-10-28 11:15:18.372602	2026-10-29 14:57:13.982125	\N	48748	troca do tonner 	100	\N	\N	\N	\N	\N
344	29	manutencao	FECHADO	Impressão com falhas		2026-10-28 12:24:05.886371	2026-10-29 14:57:46.796564	\N	88430	configurações de rede  	100	\N	\N	\N	\N	\N
346	49	manutencao	FECHADO	Impressão com falhas		2026-11-03 08:35:15.814781	2026-11-03 10:46:01.158433	\N	1056522	Sujeira no scaner 	100	\N	\N	\N	\N	\N
348	27	manutencao	FECHADO	Outros - Ver observações	Bandeja de alimentação de papel emperrada.	2026-11-03 09:06:11.641614	2026-11-03 10:46:43.074911	\N	53425	Bandeja emperrada 	100	\N	\N	\N	\N	\N
347	29	manutencao	FECHADO	Impressão com falhas		2026-11-03 09:04:08.166911	2026-11-03 10:47:40.67911	\N	88658	Instalação de Drive 	100	\N	\N	\N	\N	\N
350	6	recarga	FECHADO	\N	\N	2026-11-03 10:45:54.831748	2026-11-04 10:30:05.351239	\N	22865	Troca do tonner 	100	\N	\N	\N	\N	\N
353	32	recarga	FECHADO	\N	\N	2026-11-03 12:47:33.395076	2026-11-04 10:30:38.803032	\N	235564	Troca do tonner 	100	\N	\N	\N	\N	\N
352	2	manutencao	FECHADO	Não puxa o papel		2026-11-03 11:05:05.243079	2026-11-05 08:57:45.523351	\N	65675	Atolamento 	100	\N	\N	\N	\N	\N
351	26	recarga	FECHADO	\N	\N	2026-11-03 10:51:47.915523	2026-11-05 08:58:19.365407	\N	69642	Troca do tonner 	100	\N	\N	\N	\N	\N
354	2	recarga	FECHADO	\N	\N	2026-11-04 15:38:09.322331	2026-11-09 14:39:56.305721	\N	65675	Troca do tonner 	100	\N	\N	\N	\N	\N
349	15	manutencao	FECHADO	Outros - Ver observações	Conexão modelo 	2026-11-03 10:14:41.521043	2026-11-10 09:47:29.212829	\N	77951	Troca do tonner 	100	\N	\N	\N	\N	\N
356	48	recarga	FECHADO	\N	\N	2026-11-10 08:22:22.865595	2026-11-10 14:45:09.325237	\N	822814	Troca do tonner 	100	\N	\N	\N	\N	\N
355	3	recarga	FECHADO	\N	\N	2026-11-09 14:27:43.423187	2026-11-10 14:45:54.612221	\N	38840	Troca do tonner 	100	\N	\N	\N	\N	\N
357	14	recarga	FECHADO	\N	\N	2026-11-10 09:21:28.521672	2026-11-10 14:47:31.751148	\N	25457	Troca do tonner 	100	\N	\N	\N	\N	\N
359	13	recarga	FECHADO	\N	\N	2026-11-11 08:09:26.580965	2026-11-11 11:28:30.485909	\N	19780	Troca do tonner 	100	\N	\N	\N	\N	\N
358	2	recarga	FECHADO	\N	\N	2026-11-10 10:18:25.537637	2026-11-11 11:28:58.38008	\N	66185	Troca do tonner 	100	\N	\N	\N	\N	\N
361	7	recarga	FECHADO	\N	\N	2026-11-11 14:03:47.251277	2026-11-12 11:31:19.731296	\N	129715	Troca do tonner 	100	\N	\N	\N	\N	\N
363	4	recarga	FECHADO	\N	\N	2026-11-12 08:10:52.012161	2026-11-12 12:08:41.775249	\N	17175	Troca do tonner 	100	\N	\N	\N	\N	\N
364	39	recarga	FECHADO	\N	\N	2026-11-12 08:57:11.929131	2026-11-12 16:01:17.360081	\N	9370	Troca do tonner 	100	\N	\N	\N	\N	\N
362	16	recarga	FECHADO	\N	\N	2026-11-11 15:54:21.30833	2026-11-13 08:17:33.498212	\N	146376	Troca do tonner 	100	\N	\N	\N	\N	\N
365	53	recarga	FECHADO	\N	\N	2026-11-12 12:49:48.224151	2026-11-13 11:44:21.615911	\N	1897136	Troca do tonner 	100	\N	\N	\N	\N	\N
360	8	recarga	FECHADO	\N	\N	2026-11-11 13:34:14.948853	2026-11-13 11:45:15.409448	\N	173794	Troca do tonner 	100	\N	\N	\N	\N	\N
367	9	recarga	FECHADO	\N	\N	2026-11-16 08:23:23.397663	2026-11-17 08:17:03.118909	\N	63397	Troca do tonner 	100	\N	\N	\N	\N	\N
366	36	recarga	FECHADO	\N	\N	2026-11-13 15:57:21.757526	2026-11-17 08:17:52.857591	\N	98408	Troca do tonner 	100	\N	\N	\N	\N	\N
368	17	recarga	FECHADO	\N	\N	2026-11-17 08:56:04.598061	2026-11-17 10:42:19.966145	\N	90147	Troca do tonner 	100	\N	\N	\N	\N	\N
369	57	recarga	FECHADO	\N	\N	2026-11-18 11:43:57.73622	2026-11-19 14:09:01.958461	\N	215681	troca do tonner 	100	\N	\N	\N	\N	\N
372	5	recarga	FECHADO	\N	\N	2026-11-19 15:45:59.958308	2026-11-23 11:18:04.700837	\N	111306	Troca do tonner 	100	\N	\N	\N	\N	\N
371	25	recarga	FECHADO	\N	\N	2026-11-19 11:24:36.261094	2026-11-23 11:19:03.225727	\N	56693	Troca do tonner 	100	\N	\N	\N	\N	\N
373	4	manutencao	FECHADO	Outros - Ver observações	Msg mandando desligar e ligar.	2026-11-23 13:51:15.446479	2026-11-24 09:31:18.305344	\N	65268	Configurações no sistema 	100	\N	\N	\N	\N	\N
374	35	recarga	FECHADO	\N	\N	2026-11-23 15:58:51.146019	2026-11-24 16:12:29.377213	\N	60219	Troca do tonner 	100	\N	\N	\N	\N	\N
375	27	recarga	FECHADO	\N	\N	2026-11-24 08:32:26.342283	2026-11-24 16:13:06.170527	\N	55555	Troca do tonner 	100	\N	\N	\N	\N	\N
379	23	manutencao	FECHADO	Outros - Ver observações	Não imprime 	2026-11-26 09:04:54.599734	2026-11-26 11:02:57.342021	\N	151857	Manutenção 	100	\N	\N	\N	\N	\N
377	47	recarga	FECHADO	\N	\N	2026-11-24 14:54:23.716612	2026-11-26 11:03:39.440835	\N	18493	Troca do tonner 	100	\N	\N	\N	\N	\N
378	29	manutencao	FECHADO	Outros - Ver observações	Não está conectada para impressão 	2026-11-26 06:54:56.011103	2026-11-26 15:13:26.214595	\N	90542	troca do tonner 	100	\N	\N	\N	\N	\N
376	20	recarga	FECHADO	\N	\N	2026-11-24 11:55:41.327165	2026-11-26 15:14:28.017875	\N	60028	troca do tonner 	100	\N	\N	\N	\N	\N
380	10	recarga	FECHADO	\N	\N	2026-11-26 10:34:46.486246	2026-11-27 11:51:27.784897	\N	98501	Troca do tonner 	100	\N	\N	\N	\N	\N
381	34	recarga	FECHADO	\N	\N	2026-11-26 10:41:58.097406	2026-11-27 11:52:09.038745	\N	79670	Troca do tonner 	100	\N	\N	\N	\N	\N
382	30	manutencao	FECHADO	Outros - Ver observações	Reposição de tonner 	2026-11-26 12:23:59.281828	2026-11-27 11:52:38.260095	\N	89580	Troca do tonner 	100	\N	\N	\N	\N	\N
383	18	recarga	FECHADO	\N	\N	2026-11-26 15:14:02.66311	2026-11-27 11:53:13.701506	\N	174746	Troca do tonner 	100	\N	\N	\N	\N	\N
384	7	recarga	FECHADO	\N	\N	2026-11-26 16:44:05.574371	2026-11-27 11:53:54.090393	\N	133345	Troca do tonner 	100	\N	\N	\N	\N	\N
386	51	recarga	FECHADO	\N	\N	2026-11-26 17:43:44.448182	2026-11-27 11:54:22.597448	\N	996150	Troca do tonner 	100	\N	\N	\N	\N	\N
387	32	recarga	FECHADO	\N	\N	2026-11-27 08:23:12.426007	2026-11-27 11:55:05.727962	\N	248684	Troca do tonner 	100	\N	\N	\N	\N	\N
385	46	recarga	FECHADO	\N	\N	2026-11-26 17:25:23.323571	2026-11-30 08:24:58.660353	\N	100773	Troca do tonner 	100	\N	\N	\N	\N	\N
388	6	recarga	FECHADO	\N	\N	2026-11-27 12:43:16.293907	2026-12-01 11:09:36.57739	\N	27845	Troca do tonner 	100	\N	\N	\N	\N	\N
390	46	recarga	FECHADO	\N	\N	2026-11-30 19:11:20.974027	2026-12-02 15:38:27.078398	\N	101963	Troca do tonner magenta 	100	\N	\N	\N	\N	\N
389	21	manutencao	FECHADO	Outros - Ver observações	Conecção com Pcs pra impressão	2026-11-30 11:14:25.919536	2026-12-01 11:08:37.376922	\N	7587	Configuração de rede 	100	\N	\N	\N	\N	\N
392	4	recarga	FECHADO	\N	\N	2026-12-01 14:26:55.351641	2026-12-02 15:36:53.775086	\N	65654	Troca do tonner 	100	\N	\N	\N	\N	\N
391	1	manutencao	FECHADO	Outros - Ver observações	Impressora não se comunica com o computador. 	2026-12-01 10:56:09.996099	2026-12-02 15:37:46.70773	\N	50168	Configuração de rede 	100	\N	\N	\N	\N	\N
393	8	recarga	FECHADO	\N	\N	2026-12-02 07:57:20.555446	2026-12-02 15:38:54.744685	\N	178602	Troca do tonner 	100	\N	\N	\N	\N	\N
370	14	manutencao	FECHADO	Outros - Ver observações	Instalação da Internet e impressora.	2026-11-19 10:46:09.27448	2026-12-03 08:47:22.514312	\N	4545444	obs: chamado aberto errado, era para Wallace!!! 	100	\N	\N	\N	\N	\N
395	50	recarga	FECHADO	\N	\N	2026-12-02 14:33:32.98515	2026-12-03 11:10:52.590745	\N	2155216	troca do tonner 	100	\N	\N	\N	\N	\N
394	19	recarga	FECHADO	\N	\N	2026-12-02 14:33:24.828466	2026-12-03 11:11:45.138058	\N	121132	troca do tonner 	100	\N	\N	\N	\N	\N
396	33	recarga	FECHADO	\N	\N	2026-12-03 09:05:26.812999	2026-12-03 11:12:04.630551	\N	104211	troca do tonner 	100	\N	\N	\N	\N	\N
398	16	recarga	FECHADO	\N	\N	2026-12-03 15:05:44.290829	2026-12-04 09:06:37.23487	\N	150216	Troca do tonner 	100	\N	\N	\N	\N	\N
399	49	recarga	FECHADO	\N	\N	2026-12-04 09:05:25.016496	2026-12-07 08:21:10.825708	\N	1160322	Troca do tonner 	100	\N	\N	\N	\N	\N
397	29	recarga	FECHADO	\N	\N	2026-12-03 14:20:03.993588	2026-12-07 08:21:42.177218	\N	91527	Troca do tonner 	100	\N	\N	\N	\N	\N
400	2	recarga	FECHADO	\N	\N	2026-12-07 09:56:00.642637	2026-12-07 14:52:59.940693	\N	150316	configuração de rede 	100	\N	\N	\N	\N	\N
401	26	recarga	FECHADO	\N	\N	2026-12-07 13:29:59.95946	2026-12-07 14:53:24.061857	\N	70951	troca do tonner 	100	\N	\N	\N	\N	\N
402	10	recarga	FECHADO	\N	\N	2026-12-07 16:45:59.452	2026-12-10 08:42:53.120404	\N	105028	Troca do tonner 	100	\N	\N	\N	\N	\N
403	13	recarga	FECHADO	\N	\N	2026-12-09 09:12:17.617587	2026-12-10 08:43:41.308469	\N	23170	Troca do tonner 	100	\N	\N	\N	\N	\N
404	16	manutencao	FECHADO	Está amassando papel		2026-12-09 09:23:48.72645	2026-12-10 08:44:31.482263	\N	150406	Instalação de drivers 	100	\N	\N	\N	\N	\N
405	32	recarga	ABERTO	\N	\N	2026-12-10 13:47:15.746137	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
408	34	recarga	ABERTO	\N	\N	2026-12-11 09:22:54.01862	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
407	14	recarga	FECHADO	\N	\N	2026-12-10 16:29:37.922592	2026-12-11 10:11:36.137659	\N	26075	Troca do tonner 	100	\N	\N	\N	\N	\N
406	16	manutencao	FECHADO	Não puxa o papel		2026-12-10 15:44:21.588749	2026-12-11 10:12:35.505599	\N	151196	Atolamento 	100	\N	\N	\N	\N	\N
409	36	recarga	ABERTO	\N	\N	2026-12-11 16:46:15.732216	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
410	3	recarga	ABERTO	\N	\N	2026-12-12 02:02:01.614687	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
411	15	recarga	ABERTO	\N	\N	2026-12-14 09:12:09.394773	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
412	35	recarga	ABERTO	\N	\N	2026-12-14 11:06:39.797977	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
\.


--
-- Data for Name: documentos_fiscais; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.documentos_fiscais (id, tipo_doc, numero_doc, serie_doc, chave_nfe, data_entrada, usuario_id) FROM stdin;
\.


--
-- Data for Name: entregas_alunos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.entregas_alunos (id, aluno_id, produto_id, tamanho, quantidade, data_entrega, usuario_id, local_id, observacao, turma_id) FROM stdin;
412	162	3	\N	30	2026-06-30 11:34:13.451402-03	\N	47	Entrega consolidada em lote para a turma. | Lote adicional inserido	\N
414	163	4	\N	5	2026-07-03 14:41:04.423763-03	\N	47	Entrega consolidada em lote para a turma.	\N
\.


--
-- Data for Name: entregas_professores; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.entregas_professores (id, professor_id, produto_id, usuario_id, local_id, data_entrega) FROM stdin;
\.


--
-- Data for Name: estoque; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.estoque (id, produto_id, tamanho, quantidade, ultima_atualizacao) FROM stdin;
\.


--
-- Data for Name: estoque_grades; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.estoque_grades (id, produto_id, tamanho, quantidade) FROM stdin;
\.


--
-- Data for Name: estoque_individual; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.estoque_individual (id, produto_id, local_id, numero_serie, status, data_entrada) FROM stdin;
\.


--
-- Data for Name: estoque_por_local; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.estoque_por_local (id, local_id, produto_id, tamanho, quantidade) FROM stdin;
325	37	11	06	79
324	37	7	06	77
339	37	13	10	66
347	37	13	12	66
355	37	13	14	66
363	37	13	16	66
371	37	13	PP	66
379	37	13	P	66
387	37	13	M	67
395	37	13	G	67
403	37	13	GG	67
411	37	13	EGG	67
308	37	7	02	67
309	37	11	02	69
310	37	12	02	69
312	37	10	02	69
313	37	9	02	69
316	37	7	04	32
321	37	9	04	34
320	37	10	04	34
317	37	11	04	34
318	37	12	04	34
322	37	14	04	33
3437	19	13	10	117
3837	19	13	12	119
4237	19	13	14	121
4637	19	13	16	122
143	19	13	02	122
142	19	13	04	122
2637	19	13	06	122
3037	19	13	08	122
5037	19	13	PP	122
5437	19	13	P	122
5837	19	13	M	121
6237	19	13	G	122
6637	19	13	GG	121
7037	19	13	EGG	122
433	3	3	N/A	0
434	3	4	N/A	0
435	3	5	N/A	0
436	3	6	N/A	0
410	37	14	GG	78
402	37	14	G	77
394	37	14	M	78
386	37	14	P	78
378	37	14	PP	78
338	37	14	08	78
370	37	14	16	78
362	37	14	14	78
354	37	14	12	78
346	37	14	10	78
348	37	7	12	77
356	37	7	14	77
364	37	7	16	77
372	37	7	PP	77
380	37	7	P	77
388	37	7	M	77
396	37	7	G	77
404	37	7	GG	77
412	37	7	EGG	77
311	37	8	02	69
314	37	14	02	63
319	37	8	04	34
413	37	11	EGG	79
405	37	11	GG	79
397	37	11	G	79
389	37	11	M	79
381	37	11	P	79
373	37	11	PP	79
365	37	11	16	79
357	37	11	14	79
349	37	11	12	79
341	37	11	10	79
374	37	12	PP	79
366	37	12	16	79
358	37	12	14	79
350	37	12	12	79
342	37	12	10	79
414	37	12	EGG	79
406	37	12	GG	79
398	37	12	G	79
390	37	12	M	79
382	37	12	P	79
391	37	8	M	79
383	37	8	P	79
375	37	8	PP	79
335	37	8	08	79
327	37	8	06	79
367	37	8	16	79
359	37	8	14	79
351	37	8	12	79
343	37	8	10	79
416	37	10	EGG	79
408	37	10	GG	79
400	37	10	G	79
392	37	10	M	79
384	37	10	P	79
376	37	10	PP	79
368	37	10	16	79
360	37	10	14	79
352	37	10	12	79
344	37	10	10	79
418	37	14	EGG	78
417	37	9	EGG	79
409	37	9	GG	79
401	37	9	G	79
393	37	9	M	79
385	37	9	P	79
377	37	9	PP	79
337	37	9	08	79
369	37	9	16	79
361	37	9	14	79
353	37	9	12	79
345	37	9	10	79
306	37	15	43	79
305	37	15	42	79
304	37	15	41	79
303	37	15	40	79
302	37	15	39	79
301	37	15	38	79
300	37	15	37	79
299	37	15	36	79
298	37	15	35	78
297	37	15	34	79
296	37	15	33	79
295	37	15	32	79
294	37	15	31	79
293	37	15	30	79
292	37	15	29	79
291	37	15	28	79
290	37	15	27	79
289	37	15	26	79
288	37	15	25	79
287	37	15	24	79
285	37	15	22	69
286	37	15	23	34
1840	22	13	02	100
2240	22	13	04	100
2190	22	14	02	100
2590	22	14	04	100
2990	22	14	06	100
4190	22	14	12	100
4590	22	14	14	100
4990	22	14	16	100
5390	22	14	PP	100
5790	22	14	P	100
6190	22	14	M	100
6590	22	14	G	100
6990	22	14	GG	100
2340	22	11	04	100
2740	22	11	06	100
3140	22	11	08	100
3540	22	11	10	100
3940	22	11	12	100
4340	22	11	14	100
4740	22	11	16	100
5140	22	11	PP	100
5540	22	11	P	100
5940	22	11	M	100
6340	22	11	G	100
6740	22	11	GG	100
7140	22	11	EGG	100
1990	22	12	02	100
2790	22	12	06	100
3190	22	12	08	100
3590	22	12	10	100
3990	22	12	12	100
4390	22	12	14	100
4790	22	12	16	100
5190	22	12	PP	100
5590	22	12	P	100
5990	22	12	M	100
6390	22	12	G	100
6790	22	12	GG	100
7190	22	12	EGG	100
2040	22	8	02	100
2440	22	8	04	100
2840	22	8	06	100
3240	22	8	08	100
3640	22	8	10	100
4440	22	8	14	100
4840	22	8	16	100
5240	22	8	PP	100
5640	22	8	P	100
6040	22	8	M	100
6440	22	8	G	100
6840	22	8	GG	100
7240	22	8	EGG	100
2090	22	10	02	100
2490	22	10	04	100
2890	22	10	06	100
3290	22	10	08	100
3690	22	10	10	100
4090	22	10	12	100
4490	22	10	14	100
5290	22	10	PP	100
5690	22	10	P	100
6090	22	10	M	100
6490	22	10	G	100
6890	22	10	GG	100
2140	22	9	02	100
2540	22	9	04	100
2940	22	9	06	100
3340	22	9	08	100
3740	22	9	10	100
4140	22	9	12	100
4940	22	9	16	100
5340	22	9	PP	100
5740	22	9	P	100
6140	22	9	M	100
6540	22	9	G	100
6940	22	9	GG	100
1181	22	15	22	100
1182	22	15	23	100
1183	22	15	24	100
1184	22	15	25	100
1185	22	15	26	100
1186	22	15	27	100
1187	22	15	28	100
1188	22	15	29	100
1189	22	15	30	100
1190	22	15	31	100
1191	22	15	32	100
1192	22	15	33	100
1194	22	15	35	100
1195	22	15	36	100
1196	22	15	37	100
1197	22	15	38	100
1198	22	15	39	100
1199	22	15	40	100
1200	22	15	41	100
1201	22	15	42	100
1202	22	15	43	100
3890	22	7	12	101
4290	22	7	14	101
4690	22	7	16	101
1890	22	7	02	101
2290	22	7	04	101
2690	22	7	06	101
3090	22	7	08	101
5090	22	7	PP	101
5490	22	7	P	101
5890	22	7	M	101
6290	22	7	G	101
6690	22	7	GG	101
7090	22	7	EGG	101
689	47	1	N/A	5
690	47	2	N/A	5
693	47	5	N/A	5
691	47	3	N/A	7
692	47	4	N/A	0
3790	22	14	10	60
4040	22	8	12	80
4540	22	9	14	80
4890	22	10	16	80
1940	22	11	02	80
2390	22	12	04	80
2640	22	13	06	80
3390	22	14	08	80
1193	22	15	34	80
3490	22	7	10	81
1710	47	15	23	35
545	22	1	N/A	50
546	22	2	N/A	50
547	22	3	N/A	50
548	22	4	N/A	50
549	22	5	N/A	50
1225	24	15	22	0
1226	24	15	23	0
1227	24	15	24	0
1228	24	15	25	0
3187	19	12	08	19
2387	19	12	04	21
1116	19	15	23	20
1115	19	15	22	16
6587	19	14	G	22
5787	19	14	P	22
2187	19	14	02	22
4987	19	14	16	21
4587	19	14	14	21
4187	19	14	12	22
3737	19	9	10	12
3137	19	11	08	13
2087	19	10	02	13
3087	19	7	08	20
3787	19	14	10	15
530	19	4	N/A	0
1696	46	15	31	0
2544	26	9	04	7
2444	26	8	04	6
2344	26	11	04	6
1894	26	7	02	5
2094	26	10	02	5
1994	26	12	02	5
2197	29	14	02	0
2358	41	11	04	0
2519	1	9	04	0
2679	11	7	06	0
2999	31	14	06	0
3159	42	11	08	0
3320	2	9	08	0
3480	12	7	10	0
3800	32	14	10	0
3960	43	11	12	0
4121	3	9	12	0
4281	13	7	14	0
4601	33	14	14	0
4761	44	11	16	0
4922	4	9	16	0
5082	14	7	PP	0
5402	34	14	PP	0
5562	45	11	P	0
5723	5	9	P	0
5883	15	7	M	0
6203	35	14	M	0
6363	46	11	G	0
6524	6	9	G	0
6684	16	7	GG	0
7004	36	14	GG	0
7164	47	11	EGG	0
329	37	9	06	79
333	37	11	08	79
334	37	12	08	79
326	37	12	06	79
336	37	10	08	79
328	37	10	06	79
330	37	14	06	78
332	37	7	08	77
419	1	1	N/A	0
420	1	2	N/A	0
421	1	3	N/A	0
422	1	4	N/A	0
423	1	5	N/A	0
424	1	6	N/A	0
425	2	1	N/A	0
426	2	2	N/A	0
427	2	3	N/A	0
428	2	4	N/A	0
429	2	5	N/A	0
430	2	6	N/A	0
431	3	1	N/A	0
432	3	2	N/A	0
437	4	1	N/A	0
438	4	2	N/A	0
439	4	3	N/A	0
440	4	4	N/A	0
441	4	5	N/A	0
442	4	6	N/A	0
443	5	1	N/A	0
444	5	2	N/A	0
445	5	3	N/A	0
446	5	4	N/A	0
447	5	5	N/A	0
448	5	6	N/A	0
449	6	1	N/A	0
450	6	2	N/A	0
451	6	3	N/A	0
452	6	4	N/A	0
453	6	5	N/A	0
454	6	6	N/A	0
455	7	1	N/A	0
456	7	2	N/A	0
457	7	3	N/A	0
458	7	4	N/A	0
459	7	5	N/A	0
460	7	6	N/A	0
461	8	1	N/A	0
462	8	2	N/A	0
463	8	3	N/A	0
464	8	4	N/A	0
465	8	5	N/A	0
466	8	6	N/A	0
467	9	1	N/A	0
468	9	2	N/A	0
469	9	3	N/A	0
470	9	4	N/A	0
471	9	5	N/A	0
472	9	6	N/A	0
473	10	1	N/A	0
474	10	2	N/A	0
284	37	6	N/A	100
141	19	1	N/A	20
340	37	7	10	77
279	37	1	N/A	25
280	37	2	N/A	35
282	37	4	N/A	35
283	37	5	N/A	35
281	37	3	N/A	3
475	10	3	N/A	0
476	10	4	N/A	0
477	10	5	N/A	0
478	10	6	N/A	0
479	11	1	N/A	0
480	11	2	N/A	0
481	11	3	N/A	0
482	11	4	N/A	0
483	11	5	N/A	0
484	11	6	N/A	0
485	12	1	N/A	0
486	12	2	N/A	0
487	12	3	N/A	0
488	12	4	N/A	0
489	12	5	N/A	0
490	12	6	N/A	0
491	13	1	N/A	0
492	13	2	N/A	0
493	13	3	N/A	0
494	13	4	N/A	0
495	13	5	N/A	0
496	13	6	N/A	0
497	14	1	N/A	0
498	14	2	N/A	0
499	14	3	N/A	0
500	14	4	N/A	0
501	14	5	N/A	0
502	14	6	N/A	0
503	15	1	N/A	0
504	15	2	N/A	0
505	15	3	N/A	0
506	15	4	N/A	0
507	15	5	N/A	0
508	15	6	N/A	0
509	16	1	N/A	0
510	16	2	N/A	0
511	16	3	N/A	0
512	16	4	N/A	0
513	16	5	N/A	0
514	16	6	N/A	0
515	17	1	N/A	0
516	17	2	N/A	0
517	17	3	N/A	0
518	17	4	N/A	0
519	17	5	N/A	0
520	17	6	N/A	0
521	18	1	N/A	0
522	18	2	N/A	0
523	18	3	N/A	0
524	18	4	N/A	0
525	18	5	N/A	0
526	18	6	N/A	0
532	19	6	N/A	0
533	20	1	N/A	0
534	20	2	N/A	0
535	20	3	N/A	0
536	20	4	N/A	0
537	20	5	N/A	0
538	20	6	N/A	0
539	21	1	N/A	0
540	21	2	N/A	0
541	21	3	N/A	0
542	21	4	N/A	0
543	21	5	N/A	0
544	21	6	N/A	0
550	22	6	N/A	0
551	23	1	N/A	0
552	23	2	N/A	0
553	23	3	N/A	0
554	23	4	N/A	0
555	23	5	N/A	0
556	23	6	N/A	0
557	24	1	N/A	0
558	24	2	N/A	0
559	24	3	N/A	0
560	24	4	N/A	0
561	24	5	N/A	0
562	24	6	N/A	0
563	25	1	N/A	0
564	25	2	N/A	0
565	25	3	N/A	0
566	25	4	N/A	0
567	25	5	N/A	0
568	25	6	N/A	0
574	26	6	N/A	0
575	27	1	N/A	0
576	27	2	N/A	0
577	27	3	N/A	0
578	27	4	N/A	0
579	27	5	N/A	0
580	27	6	N/A	0
581	28	1	N/A	0
582	28	2	N/A	0
583	28	3	N/A	0
584	28	4	N/A	0
585	28	5	N/A	0
586	28	6	N/A	0
587	29	1	N/A	0
588	29	2	N/A	0
589	29	3	N/A	0
590	29	4	N/A	0
591	29	5	N/A	0
592	29	6	N/A	0
593	30	1	N/A	0
594	30	2	N/A	0
595	30	3	N/A	0
596	30	4	N/A	0
597	30	5	N/A	0
598	30	6	N/A	0
599	31	1	N/A	0
600	31	2	N/A	0
601	31	3	N/A	0
602	31	4	N/A	0
603	31	5	N/A	0
604	31	6	N/A	0
605	32	1	N/A	0
606	32	2	N/A	0
607	32	3	N/A	0
608	32	4	N/A	0
609	32	5	N/A	0
610	32	6	N/A	0
611	33	1	N/A	0
612	33	2	N/A	0
613	33	3	N/A	0
614	33	4	N/A	0
615	33	5	N/A	0
616	33	6	N/A	0
617	34	1	N/A	0
618	34	2	N/A	0
619	34	3	N/A	0
620	34	4	N/A	0
621	34	5	N/A	0
622	34	6	N/A	0
623	35	1	N/A	0
624	35	2	N/A	0
625	35	3	N/A	0
626	35	4	N/A	0
627	35	5	N/A	0
628	35	6	N/A	0
629	36	1	N/A	0
630	36	2	N/A	0
631	36	3	N/A	0
632	36	4	N/A	0
633	36	5	N/A	0
635	38	1	N/A	0
636	38	2	N/A	0
637	38	3	N/A	0
634	36	6	N/A	-1
528	19	2	N/A	10
529	19	3	N/A	10
531	19	5	N/A	10
638	38	4	N/A	0
639	38	5	N/A	0
640	38	6	N/A	0
641	39	1	N/A	0
642	39	2	N/A	0
643	39	3	N/A	0
644	39	4	N/A	0
645	39	5	N/A	0
646	39	6	N/A	0
647	40	1	N/A	0
648	40	2	N/A	0
649	40	3	N/A	0
650	40	4	N/A	0
651	40	5	N/A	0
652	40	6	N/A	0
653	41	1	N/A	0
654	41	2	N/A	0
655	41	3	N/A	0
656	41	4	N/A	0
657	41	5	N/A	0
658	41	6	N/A	0
659	42	1	N/A	0
660	42	2	N/A	0
661	42	3	N/A	0
662	42	4	N/A	0
663	42	5	N/A	0
664	42	6	N/A	0
665	43	1	N/A	0
666	43	2	N/A	0
667	43	3	N/A	0
668	43	4	N/A	0
669	43	5	N/A	0
670	43	6	N/A	0
671	44	1	N/A	0
672	44	2	N/A	0
673	44	3	N/A	0
674	44	4	N/A	0
675	44	5	N/A	0
676	44	6	N/A	0
677	45	1	N/A	0
678	45	2	N/A	0
679	45	3	N/A	0
680	45	4	N/A	0
681	45	5	N/A	0
682	45	6	N/A	0
683	46	1	N/A	0
684	46	2	N/A	0
685	46	3	N/A	0
686	46	4	N/A	0
687	46	5	N/A	0
688	46	6	N/A	0
694	47	6	N/A	0
695	48	1	N/A	0
696	48	2	N/A	0
697	48	3	N/A	0
698	48	4	N/A	0
699	48	5	N/A	0
700	48	6	N/A	0
707	50	1	N/A	0
708	50	2	N/A	0
709	50	3	N/A	0
710	50	4	N/A	0
711	50	5	N/A	0
712	50	6	N/A	0
713	51	1	N/A	0
714	51	2	N/A	0
715	51	3	N/A	0
716	51	4	N/A	0
717	51	5	N/A	0
718	51	6	N/A	0
719	1	15	22	0
720	1	15	23	0
721	1	15	24	0
722	1	15	25	0
723	1	15	26	0
724	1	15	27	0
725	1	15	28	0
726	1	15	29	0
727	1	15	30	0
728	1	15	31	0
729	1	15	32	0
730	1	15	33	0
731	1	15	34	0
732	1	15	35	0
733	1	15	36	0
734	1	15	37	0
735	1	15	38	0
736	1	15	39	0
737	1	15	40	0
738	1	15	41	0
739	1	15	42	0
740	1	15	43	0
741	2	15	22	0
742	2	15	23	0
743	2	15	24	0
744	2	15	25	0
745	2	15	26	0
746	2	15	27	0
747	2	15	28	0
748	2	15	29	0
749	2	15	30	0
750	2	15	31	0
751	2	15	32	0
752	2	15	33	0
753	2	15	34	0
754	2	15	35	0
755	2	15	36	0
756	2	15	37	0
757	2	15	38	0
758	2	15	39	0
759	2	15	40	0
760	2	15	41	0
761	2	15	42	0
762	2	15	43	0
763	3	15	22	0
764	3	15	23	0
765	3	15	24	0
766	3	15	25	0
767	3	15	26	0
768	3	15	27	0
769	3	15	28	0
770	3	15	29	0
771	3	15	30	0
772	3	15	31	0
773	3	15	32	0
774	3	15	33	0
775	3	15	34	0
776	3	15	35	0
777	3	15	36	0
778	3	15	37	0
779	3	15	38	0
780	3	15	39	0
781	3	15	40	0
782	3	15	41	0
783	3	15	42	0
784	3	15	43	0
785	4	15	22	0
786	4	15	23	0
787	4	15	24	0
788	4	15	25	0
789	4	15	26	0
790	4	15	27	0
791	4	15	28	0
792	4	15	29	0
793	4	15	30	0
794	4	15	31	0
795	4	15	32	0
796	4	15	33	0
797	4	15	34	0
798	4	15	35	0
799	4	15	36	0
800	4	15	37	0
801	4	15	38	0
802	4	15	39	0
803	4	15	40	0
804	4	15	41	0
805	4	15	42	0
806	4	15	43	0
807	5	15	22	0
808	5	15	23	0
809	5	15	24	0
810	5	15	25	0
811	5	15	26	0
812	5	15	27	0
813	5	15	28	0
814	5	15	29	0
815	5	15	30	0
816	5	15	31	0
817	5	15	32	0
818	5	15	33	0
819	5	15	34	0
820	5	15	35	0
821	5	15	36	0
822	5	15	37	0
823	5	15	38	0
824	5	15	39	0
825	5	15	40	0
826	5	15	41	0
827	5	15	42	0
828	5	15	43	0
829	6	15	22	0
830	6	15	23	0
831	6	15	24	0
832	6	15	25	0
833	6	15	26	0
834	6	15	27	0
835	6	15	28	0
836	6	15	29	0
837	6	15	30	0
838	6	15	31	0
839	6	15	32	0
840	6	15	33	0
841	6	15	34	0
842	6	15	35	0
843	6	15	36	0
844	6	15	37	0
845	6	15	38	0
846	6	15	39	0
847	6	15	40	0
848	6	15	41	0
849	6	15	42	0
850	6	15	43	0
851	7	15	22	0
852	7	15	23	0
853	7	15	24	0
854	7	15	25	0
855	7	15	26	0
856	7	15	27	0
857	7	15	28	0
858	7	15	29	0
859	7	15	30	0
860	7	15	31	0
861	7	15	32	0
862	7	15	33	0
863	7	15	34	0
864	7	15	35	0
865	7	15	36	0
866	7	15	37	0
867	7	15	38	0
868	7	15	39	0
869	7	15	40	0
870	7	15	41	0
871	7	15	42	0
872	7	15	43	0
873	8	15	22	0
874	8	15	23	0
875	8	15	24	0
876	8	15	25	0
877	8	15	26	0
878	8	15	27	0
879	8	15	28	0
880	8	15	29	0
881	8	15	30	0
882	8	15	31	0
883	8	15	32	0
884	8	15	33	0
885	8	15	34	0
886	8	15	35	0
887	8	15	36	0
888	8	15	37	0
889	8	15	38	0
890	8	15	39	0
891	8	15	40	0
892	8	15	41	0
893	8	15	42	0
894	8	15	43	0
895	9	15	22	0
896	9	15	23	0
897	9	15	24	0
898	9	15	25	0
899	9	15	26	0
900	9	15	27	0
901	9	15	28	0
902	9	15	29	0
903	9	15	30	0
904	9	15	31	0
905	9	15	32	0
906	9	15	33	0
907	9	15	34	0
908	9	15	35	0
909	9	15	36	0
910	9	15	37	0
911	9	15	38	0
912	9	15	39	0
913	9	15	40	0
914	9	15	41	0
915	9	15	42	0
916	9	15	43	0
917	10	15	22	0
918	10	15	23	0
919	10	15	24	0
920	10	15	25	0
921	10	15	26	0
922	10	15	27	0
923	10	15	28	0
924	10	15	29	0
925	10	15	30	0
926	10	15	31	0
927	10	15	32	0
928	10	15	33	0
929	10	15	34	0
930	10	15	35	0
931	10	15	36	0
932	10	15	37	0
933	10	15	38	0
934	10	15	39	0
935	10	15	40	0
936	10	15	41	0
937	10	15	42	0
938	10	15	43	0
939	11	15	22	0
940	11	15	23	0
941	11	15	24	0
942	11	15	25	0
943	11	15	26	0
944	11	15	27	0
945	11	15	28	0
946	11	15	29	0
947	11	15	30	0
948	11	15	31	0
949	11	15	32	0
950	11	15	33	0
951	11	15	34	0
952	11	15	35	0
953	11	15	36	0
954	11	15	37	0
955	11	15	38	0
956	11	15	39	0
957	11	15	40	0
958	11	15	41	0
959	11	15	42	0
960	11	15	43	0
961	12	15	22	0
962	12	15	23	0
963	12	15	24	0
964	12	15	25	0
965	12	15	26	0
966	12	15	27	0
967	12	15	28	0
968	12	15	29	0
969	12	15	30	0
970	12	15	31	0
971	12	15	32	0
972	12	15	33	0
973	12	15	34	0
974	12	15	35	0
975	12	15	36	0
976	12	15	37	0
977	12	15	38	0
978	12	15	39	0
979	12	15	40	0
980	12	15	41	0
981	12	15	42	0
982	12	15	43	0
983	13	15	22	0
984	13	15	23	0
985	13	15	24	0
986	13	15	25	0
987	13	15	26	0
988	13	15	27	0
989	13	15	28	0
990	13	15	29	0
991	13	15	30	0
992	13	15	31	0
993	13	15	32	0
994	13	15	33	0
995	13	15	34	0
996	13	15	35	0
997	13	15	36	0
998	13	15	37	0
999	13	15	38	0
1000	13	15	39	0
1001	13	15	40	0
1002	13	15	41	0
1003	13	15	42	0
1004	13	15	43	0
1005	14	15	22	0
1006	14	15	23	0
1007	14	15	24	0
1008	14	15	25	0
1009	14	15	26	0
1010	14	15	27	0
1011	14	15	28	0
1012	14	15	29	0
1013	14	15	30	0
1014	14	15	31	0
1015	14	15	32	0
1016	14	15	33	0
1017	14	15	34	0
1018	14	15	35	0
1019	14	15	36	0
1020	14	15	37	0
1021	14	15	38	0
1022	14	15	39	0
1023	14	15	40	0
1024	14	15	41	0
1025	14	15	42	0
1026	14	15	43	0
1027	15	15	22	0
1028	15	15	23	0
1029	15	15	24	0
1030	15	15	25	0
1031	15	15	26	0
1032	15	15	27	0
1033	15	15	28	0
1034	15	15	29	0
1035	15	15	30	0
1036	15	15	31	0
1037	15	15	32	0
1038	15	15	33	0
1039	15	15	34	0
1040	15	15	35	0
1041	15	15	36	0
1042	15	15	37	0
1043	15	15	38	0
1044	15	15	39	0
1045	15	15	40	0
1046	15	15	41	0
1047	15	15	42	0
1048	15	15	43	0
1049	16	15	22	0
1050	16	15	23	0
1051	16	15	24	0
1052	16	15	25	0
1053	16	15	26	0
1054	16	15	27	0
1055	16	15	28	0
1056	16	15	29	0
1057	16	15	30	0
1058	16	15	31	0
1059	16	15	32	0
1060	16	15	33	0
1061	16	15	34	0
1062	16	15	35	0
1063	16	15	36	0
1064	16	15	37	0
1065	16	15	38	0
1066	16	15	39	0
1067	16	15	40	0
1068	16	15	41	0
1069	16	15	42	0
1070	16	15	43	0
1071	17	15	22	0
1072	17	15	23	0
1073	17	15	24	0
1074	17	15	25	0
1075	17	15	26	0
1076	17	15	27	0
1077	17	15	28	0
1078	17	15	29	0
1079	17	15	30	0
1080	17	15	31	0
1081	17	15	32	0
1082	17	15	33	0
1083	17	15	34	0
1084	17	15	35	0
1085	17	15	36	0
1086	17	15	37	0
1087	17	15	38	0
1088	17	15	39	0
1089	17	15	40	0
1090	17	15	41	0
1091	17	15	42	0
1092	17	15	43	0
1093	18	15	22	0
1094	18	15	23	0
1095	18	15	24	0
1096	18	15	25	0
1097	18	15	26	0
1098	18	15	27	0
1099	18	15	28	0
1100	18	15	29	0
1101	18	15	30	0
1102	18	15	31	0
1103	18	15	32	0
1104	18	15	33	0
1105	18	15	34	0
1106	18	15	35	0
1107	18	15	36	0
1108	18	15	37	0
1109	18	15	38	0
1110	18	15	39	0
1111	18	15	40	0
1112	18	15	41	0
1113	18	15	42	0
1114	18	15	43	0
1137	20	15	22	0
1138	20	15	23	0
1139	20	15	24	0
1140	20	15	25	0
1141	20	15	26	0
1142	20	15	27	0
1143	20	15	28	0
1144	20	15	29	0
1145	20	15	30	0
1146	20	15	31	0
1147	20	15	32	0
1148	20	15	33	0
1149	20	15	34	0
1150	20	15	35	0
1151	20	15	36	0
1152	20	15	37	0
1153	20	15	38	0
1154	20	15	39	0
1155	20	15	40	0
1156	20	15	41	0
1157	20	15	42	0
1158	20	15	43	0
1159	21	15	22	0
1160	21	15	23	0
1161	21	15	24	0
1162	21	15	25	0
1163	21	15	26	0
1164	21	15	27	0
1165	21	15	28	0
1166	21	15	29	0
1167	21	15	30	0
1168	21	15	31	0
1169	21	15	32	0
1170	21	15	33	0
1171	21	15	34	0
1172	21	15	35	0
1173	21	15	36	0
1174	21	15	37	0
1175	21	15	38	0
1176	21	15	39	0
1177	21	15	40	0
1178	21	15	41	0
1179	21	15	42	0
1180	21	15	43	0
1203	23	15	22	0
1204	23	15	23	0
1205	23	15	24	0
1206	23	15	25	0
1207	23	15	26	0
1208	23	15	27	0
1209	23	15	28	0
1210	23	15	29	0
1211	23	15	30	0
1212	23	15	31	0
1213	23	15	32	0
1214	23	15	33	0
1215	23	15	34	0
1216	23	15	35	0
1217	23	15	36	0
1218	23	15	37	0
1219	23	15	38	0
1220	23	15	39	0
1221	23	15	40	0
1222	23	15	41	0
1223	23	15	42	0
1224	23	15	43	0
1229	24	15	26	0
1230	24	15	27	0
1231	24	15	28	0
1232	24	15	29	0
1233	24	15	30	0
1234	24	15	31	0
1235	24	15	32	0
1236	24	15	33	0
1237	24	15	34	0
1238	24	15	35	0
1239	24	15	36	0
1240	24	15	37	0
1241	24	15	38	0
1242	24	15	39	0
1243	24	15	40	0
1244	24	15	41	0
1245	24	15	42	0
1246	24	15	43	0
1247	25	15	22	0
1248	25	15	23	0
1249	25	15	24	0
1250	25	15	25	0
1251	25	15	26	0
1252	25	15	27	0
1253	25	15	28	0
1254	25	15	29	0
1255	25	15	30	0
1256	25	15	31	0
1257	25	15	32	0
1258	25	15	33	0
1259	25	15	34	0
1260	25	15	35	0
1261	25	15	36	0
1262	25	15	37	0
1263	25	15	38	0
1264	25	15	39	0
1265	25	15	40	0
1266	25	15	41	0
1267	25	15	42	0
1268	25	15	43	0
1274	26	15	27	0
1275	26	15	28	0
1276	26	15	29	0
1277	26	15	30	0
1278	26	15	31	0
1279	26	15	32	0
1280	26	15	33	0
1134	19	15	41	21
1133	19	15	40	21
1132	19	15	39	21
1136	19	15	43	21
1135	19	15	42	21
1131	19	15	38	21
1130	19	15	37	21
1129	19	15	36	21
1128	19	15	35	21
1127	19	15	34	21
1126	19	15	33	21
1125	19	15	32	21
1124	19	15	31	21
1123	19	15	30	20
1122	19	15	29	20
1121	19	15	28	20
1120	19	15	27	21
1119	19	15	26	21
1118	19	15	25	21
1117	19	15	24	21
1281	26	15	34	0
1282	26	15	35	0
1283	26	15	36	0
1284	26	15	37	0
1285	26	15	38	0
1286	26	15	39	0
1287	26	15	40	0
1288	26	15	41	0
1289	26	15	42	0
1290	26	15	43	0
1291	27	15	22	0
1292	27	15	23	0
1293	27	15	24	0
1294	27	15	25	0
1295	27	15	26	0
1296	27	15	27	0
1297	27	15	28	0
1298	27	15	29	0
1299	27	15	30	0
1300	27	15	31	0
1301	27	15	32	0
1302	27	15	33	0
1303	27	15	34	0
1304	27	15	35	0
1305	27	15	36	0
1306	27	15	37	0
1307	27	15	38	0
1308	27	15	39	0
1309	27	15	40	0
1310	27	15	41	0
1311	27	15	42	0
1312	27	15	43	0
1313	28	15	22	0
1314	28	15	23	0
1315	28	15	24	0
1316	28	15	25	0
1317	28	15	26	0
1318	28	15	27	0
1319	28	15	28	0
1320	28	15	29	0
1321	28	15	30	0
1322	28	15	31	0
1323	28	15	32	0
1324	28	15	33	0
1325	28	15	34	0
1326	28	15	35	0
1327	28	15	36	0
1328	28	15	37	0
1329	28	15	38	0
1330	28	15	39	0
1331	28	15	40	0
1332	28	15	41	0
1333	28	15	42	0
1334	28	15	43	0
1335	29	15	22	0
1336	29	15	23	0
1337	29	15	24	0
1338	29	15	25	0
1339	29	15	26	0
1340	29	15	27	0
1341	29	15	28	0
1342	29	15	29	0
1343	29	15	30	0
1344	29	15	31	0
1345	29	15	32	0
1346	29	15	33	0
1347	29	15	34	0
1348	29	15	35	0
1349	29	15	36	0
1350	29	15	37	0
1351	29	15	38	0
1352	29	15	39	0
1353	29	15	40	0
1354	29	15	41	0
1355	29	15	42	0
1356	29	15	43	0
1357	30	15	22	0
1358	30	15	23	0
1359	30	15	24	0
1360	30	15	25	0
1361	30	15	26	0
1362	30	15	27	0
1363	30	15	28	0
1364	30	15	29	0
1365	30	15	30	0
1366	30	15	31	0
1367	30	15	32	0
1368	30	15	33	0
1369	30	15	34	0
1370	30	15	35	0
1371	30	15	36	0
1372	30	15	37	0
1373	30	15	38	0
1374	30	15	39	0
1375	30	15	40	0
1376	30	15	41	0
1377	30	15	42	0
1378	30	15	43	0
1379	31	15	22	0
1380	31	15	23	0
1381	31	15	24	0
1382	31	15	25	0
1383	31	15	26	0
1384	31	15	27	0
1385	31	15	28	0
1386	31	15	29	0
1387	31	15	30	0
1388	31	15	31	0
1389	31	15	32	0
1390	31	15	33	0
1391	31	15	34	0
1392	31	15	35	0
1393	31	15	36	0
1394	31	15	37	0
1395	31	15	38	0
1396	31	15	39	0
1397	31	15	40	0
1398	31	15	41	0
1399	31	15	42	0
1400	31	15	43	0
1401	32	15	22	0
1402	32	15	23	0
1403	32	15	24	0
1404	32	15	25	0
1405	32	15	26	0
1406	32	15	27	0
1407	32	15	28	0
1408	32	15	29	0
1409	32	15	30	0
1410	32	15	31	0
1411	32	15	32	0
1412	32	15	33	0
1413	32	15	34	0
1414	32	15	35	0
1415	32	15	36	0
1416	32	15	37	0
1417	32	15	38	0
1418	32	15	39	0
1419	32	15	40	0
1420	32	15	41	0
1421	32	15	42	0
1422	32	15	43	0
1423	33	15	22	0
1424	33	15	23	0
1425	33	15	24	0
1426	33	15	25	0
1427	33	15	26	0
1428	33	15	27	0
1429	33	15	28	0
1430	33	15	29	0
1431	33	15	30	0
1432	33	15	31	0
1433	33	15	32	0
1434	33	15	33	0
1435	33	15	34	0
1436	33	15	35	0
1437	33	15	36	0
1438	33	15	37	0
1439	33	15	38	0
1440	33	15	39	0
1441	33	15	40	0
1442	33	15	41	0
1443	33	15	42	0
1444	33	15	43	0
1445	34	15	22	0
1446	34	15	23	0
1447	34	15	24	0
1448	34	15	25	0
1449	34	15	26	0
1450	34	15	27	0
1451	34	15	28	0
1452	34	15	29	0
1453	34	15	30	0
1454	34	15	31	0
1455	34	15	32	0
1456	34	15	33	0
1457	34	15	34	0
1458	34	15	35	0
1459	34	15	36	0
1460	34	15	37	0
1461	34	15	38	0
1462	34	15	39	0
1463	34	15	40	0
1464	34	15	41	0
1465	34	15	42	0
1466	34	15	43	0
1467	35	15	22	0
1468	35	15	23	0
1469	35	15	24	0
1470	35	15	25	0
1471	35	15	26	0
1472	35	15	27	0
1473	35	15	28	0
1474	35	15	29	0
1475	35	15	30	0
1476	35	15	31	0
1477	35	15	32	0
1478	35	15	33	0
1479	35	15	34	0
1480	35	15	35	0
1481	35	15	36	0
1482	35	15	37	0
1483	35	15	38	0
1484	35	15	39	0
1485	35	15	40	0
1486	35	15	41	0
1487	35	15	42	0
1488	35	15	43	0
1489	36	15	22	0
1490	36	15	23	0
1491	36	15	24	0
1492	36	15	25	0
1493	36	15	26	0
1494	36	15	27	0
1495	36	15	28	0
1496	36	15	29	0
1497	36	15	30	0
1498	36	15	31	0
1499	36	15	32	0
1500	36	15	33	0
1501	36	15	34	0
1502	36	15	35	0
1503	36	15	36	0
1504	36	15	37	0
1505	36	15	38	0
1506	36	15	39	0
1507	36	15	40	0
1508	36	15	41	0
1509	36	15	42	0
1510	36	15	43	0
1511	38	15	22	0
1512	38	15	23	0
1513	38	15	24	0
1514	38	15	25	0
1515	38	15	26	0
1516	38	15	27	0
1517	38	15	28	0
1518	38	15	29	0
1519	38	15	30	0
1520	38	15	31	0
1521	38	15	32	0
1522	38	15	33	0
1523	38	15	34	0
1524	38	15	35	0
1525	38	15	36	0
1526	38	15	37	0
1527	38	15	38	0
1528	38	15	39	0
1529	38	15	40	0
1530	38	15	41	0
1531	38	15	42	0
1532	38	15	43	0
1533	39	15	22	0
1534	39	15	23	0
1535	39	15	24	0
1536	39	15	25	0
1537	39	15	26	0
1538	39	15	27	0
1539	39	15	28	0
1540	39	15	29	0
1541	39	15	30	0
1542	39	15	31	0
1543	39	15	32	0
1544	39	15	33	0
1545	39	15	34	0
1546	39	15	35	0
1547	39	15	36	0
1548	39	15	37	0
1549	39	15	38	0
1550	39	15	39	0
1551	39	15	40	0
1552	39	15	41	0
1553	39	15	42	0
1554	39	15	43	0
1555	40	15	22	0
1556	40	15	23	0
1557	40	15	24	0
1558	40	15	25	0
1559	40	15	26	0
1560	40	15	27	0
1561	40	15	28	0
1562	40	15	29	0
1563	40	15	30	0
1564	40	15	31	0
1565	40	15	32	0
1566	40	15	33	0
1567	40	15	34	0
1568	40	15	35	0
1569	40	15	36	0
1570	40	15	37	0
1571	40	15	38	0
1572	40	15	39	0
1573	40	15	40	0
1574	40	15	41	0
1575	40	15	42	0
1576	40	15	43	0
1577	41	15	22	0
1578	41	15	23	0
1579	41	15	24	0
1580	41	15	25	0
1581	41	15	26	0
1582	41	15	27	0
1583	41	15	28	0
1584	41	15	29	0
1585	41	15	30	0
1586	41	15	31	0
1587	41	15	32	0
1588	41	15	33	0
1589	41	15	34	0
1590	41	15	35	0
1591	41	15	36	0
1592	41	15	37	0
1593	41	15	38	0
1594	41	15	39	0
1595	41	15	40	0
1596	41	15	41	0
1597	41	15	42	0
1598	41	15	43	0
1599	42	15	22	0
1600	42	15	23	0
1601	42	15	24	0
1602	42	15	25	0
1603	42	15	26	0
1604	42	15	27	0
1605	42	15	28	0
1606	42	15	29	0
1607	42	15	30	0
1608	42	15	31	0
1609	42	15	32	0
1610	42	15	33	0
1611	42	15	34	0
1612	42	15	35	0
1613	42	15	36	0
1614	42	15	37	0
1615	42	15	38	0
1616	42	15	39	0
1617	42	15	40	0
1618	42	15	41	0
1619	42	15	42	0
1620	42	15	43	0
1621	43	15	22	0
1622	43	15	23	0
1623	43	15	24	0
1624	43	15	25	0
1625	43	15	26	0
1626	43	15	27	0
1627	43	15	28	0
1628	43	15	29	0
1629	43	15	30	0
1630	43	15	31	0
1631	43	15	32	0
1632	43	15	33	0
1633	43	15	34	0
1634	43	15	35	0
1635	43	15	36	0
1636	43	15	37	0
1637	43	15	38	0
1638	43	15	39	0
1639	43	15	40	0
1640	43	15	41	0
1641	43	15	42	0
1642	43	15	43	0
1643	44	15	22	0
1644	44	15	23	0
1645	44	15	24	0
1646	44	15	25	0
1647	44	15	26	0
1648	44	15	27	0
1649	44	15	28	0
1650	44	15	29	0
1651	44	15	30	0
1652	44	15	31	0
1653	44	15	32	0
1654	44	15	33	0
1655	44	15	34	0
1656	44	15	35	0
1657	44	15	36	0
1658	44	15	37	0
1659	44	15	38	0
1660	44	15	39	0
1661	44	15	40	0
1662	44	15	41	0
1663	44	15	42	0
1664	44	15	43	0
1665	45	15	22	0
1666	45	15	23	0
1667	45	15	24	0
1668	45	15	25	0
1669	45	15	26	0
1670	45	15	27	0
1671	45	15	28	0
1672	45	15	29	0
1673	45	15	30	0
1674	45	15	31	0
1675	45	15	32	0
1676	45	15	33	0
1677	45	15	34	0
1678	45	15	35	0
1679	45	15	36	0
1680	45	15	37	0
1681	45	15	38	0
1682	45	15	39	0
1683	45	15	40	0
1684	45	15	41	0
1685	45	15	42	0
1686	45	15	43	0
1687	46	15	22	0
1688	46	15	23	0
1689	46	15	24	0
1690	46	15	25	0
1691	46	15	26	0
1692	46	15	27	0
1693	46	15	28	0
1694	46	15	29	0
1695	46	15	30	0
1697	46	15	32	0
1698	46	15	33	0
1699	46	15	34	0
1700	46	15	35	0
1701	46	15	36	0
1702	46	15	37	0
1703	46	15	38	0
1704	46	15	39	0
1705	46	15	40	0
1706	46	15	41	0
1707	46	15	42	0
1708	46	15	43	0
1709	47	15	22	0
1711	47	15	24	0
1712	47	15	25	0
1713	47	15	26	0
1714	47	15	27	0
1715	47	15	28	0
1716	47	15	29	0
1717	47	15	30	0
1718	47	15	31	0
1719	47	15	32	0
1720	47	15	33	0
1721	47	15	34	0
1722	47	15	35	0
1723	47	15	36	0
1724	47	15	37	0
1725	47	15	38	0
1726	47	15	39	0
1727	47	15	40	0
1728	47	15	41	0
1729	47	15	42	0
1730	47	15	43	0
1731	48	15	22	0
1732	48	15	23	0
1733	48	15	24	0
1734	48	15	25	0
1735	48	15	26	0
1736	48	15	27	0
1737	48	15	28	0
1738	48	15	29	0
1739	48	15	30	0
1740	48	15	31	0
1741	48	15	32	0
1742	48	15	33	0
1743	48	15	34	0
1744	48	15	35	0
1745	48	15	36	0
1746	48	15	37	0
1747	48	15	38	0
1748	48	15	39	0
1749	48	15	40	0
1750	48	15	41	0
1751	48	15	42	0
1752	48	15	43	0
1775	50	15	22	0
1776	50	15	23	0
1777	50	15	24	0
1778	50	15	25	0
1779	50	15	26	0
1780	50	15	27	0
1781	50	15	28	0
1782	50	15	29	0
1783	50	15	30	0
1784	50	15	31	0
1785	50	15	32	0
1786	50	15	33	0
1787	50	15	34	0
1788	50	15	35	0
1789	50	15	36	0
1790	50	15	37	0
1791	50	15	38	0
1792	50	15	39	0
1793	50	15	40	0
1794	50	15	41	0
1795	50	15	42	0
1796	50	15	43	0
1797	51	15	22	0
1798	51	15	23	0
1799	51	15	24	0
1800	51	15	25	0
1801	51	15	26	0
1802	51	15	27	0
1803	51	15	28	0
1804	51	15	29	0
1805	51	15	30	0
1806	51	15	31	0
1807	51	15	32	0
1808	51	15	33	0
1809	51	15	34	0
1810	51	15	35	0
1811	51	15	36	0
1812	51	15	37	0
1813	51	15	38	0
1814	51	15	39	0
1815	51	15	40	0
1816	51	15	41	0
1817	51	15	42	0
1818	51	15	43	0
1819	1	13	02	0
1820	2	13	02	0
1821	3	13	02	0
1822	4	13	02	0
1823	5	13	02	0
1824	6	13	02	0
1825	7	13	02	0
1826	8	13	02	0
1827	9	13	02	0
1828	10	13	02	0
1829	11	13	02	0
1830	12	13	02	0
1831	13	13	02	0
1832	14	13	02	0
1833	15	13	02	0
1834	16	13	02	0
1835	17	13	02	0
1836	18	13	02	0
1838	20	13	02	0
1839	21	13	02	0
1841	23	13	02	0
1842	24	13	02	0
1843	25	13	02	0
1845	27	13	02	0
1846	28	13	02	0
1847	29	13	02	0
1848	30	13	02	0
1849	31	13	02	0
1850	32	13	02	0
1851	33	13	02	0
1852	34	13	02	0
1853	35	13	02	0
1854	36	13	02	0
1855	38	13	02	0
1856	39	13	02	0
1857	40	13	02	0
1858	41	13	02	0
1859	42	13	02	0
1860	43	13	02	0
1861	44	13	02	0
1862	45	13	02	0
1863	46	13	02	0
1865	48	13	02	0
1867	50	13	02	0
1868	51	13	02	0
1869	1	7	02	0
1870	2	7	02	0
1871	3	7	02	0
1872	4	7	02	0
1873	5	7	02	0
1874	6	7	02	0
1875	7	7	02	0
1876	8	7	02	0
1877	9	7	02	0
1878	10	7	02	0
1879	11	7	02	0
1880	12	7	02	0
1881	13	7	02	0
1882	14	7	02	0
1883	15	7	02	0
1884	16	7	02	0
1885	17	7	02	0
1886	18	7	02	0
1888	20	7	02	0
1889	21	7	02	0
1891	23	7	02	0
1892	24	7	02	0
1893	25	7	02	0
1895	27	7	02	0
1896	28	7	02	0
1897	29	7	02	0
1898	30	7	02	0
1899	31	7	02	0
1900	32	7	02	0
1901	33	7	02	0
1902	34	7	02	0
1903	35	7	02	0
1904	36	7	02	0
1905	38	7	02	0
1906	39	7	02	0
1907	40	7	02	0
1908	41	7	02	0
1909	42	7	02	0
1910	43	7	02	0
1911	44	7	02	0
1912	45	7	02	0
1913	46	7	02	0
1914	47	7	02	0
1915	48	7	02	0
1917	50	7	02	0
1918	51	7	02	0
1919	1	11	02	0
1920	2	11	02	0
1921	3	11	02	0
1922	4	11	02	0
1923	5	11	02	0
1924	6	11	02	0
1925	7	11	02	0
1926	8	11	02	0
1927	9	11	02	0
1928	10	11	02	0
1929	11	11	02	0
1930	12	11	02	0
1931	13	11	02	0
1932	14	11	02	0
1933	15	11	02	0
1934	16	11	02	0
1935	17	11	02	0
1864	47	13	02	5
1887	19	7	02	21
1936	18	11	02	0
1938	20	11	02	0
1939	21	11	02	0
1941	23	11	02	0
1942	24	11	02	0
1943	25	11	02	0
1945	27	11	02	0
1946	28	11	02	0
1947	29	11	02	0
1948	30	11	02	0
1949	31	11	02	0
1950	32	11	02	0
1951	33	11	02	0
1952	34	11	02	0
1953	35	11	02	0
1954	36	11	02	0
1955	38	11	02	0
1956	39	11	02	0
1957	40	11	02	0
1958	41	11	02	0
1959	42	11	02	0
1960	43	11	02	0
1961	44	11	02	0
1962	45	11	02	0
1963	46	11	02	0
1964	47	11	02	0
1965	48	11	02	0
1967	50	11	02	0
1968	51	11	02	0
1969	1	12	02	0
1970	2	12	02	0
1971	3	12	02	0
1972	4	12	02	0
1973	5	12	02	0
1974	6	12	02	0
1975	7	12	02	0
1976	8	12	02	0
1977	9	12	02	0
1978	10	12	02	0
1979	11	12	02	0
1980	12	12	02	0
1981	13	12	02	0
1982	14	12	02	0
1983	15	12	02	0
1984	16	12	02	0
1985	17	12	02	0
1986	18	12	02	0
1988	20	12	02	0
1989	21	12	02	0
1991	23	12	02	0
1992	24	12	02	0
1993	25	12	02	0
1995	27	12	02	0
1996	28	12	02	0
1997	29	12	02	0
1998	30	12	02	0
1999	31	12	02	0
2000	32	12	02	0
2001	33	12	02	0
2002	34	12	02	0
2003	35	12	02	0
2004	36	12	02	0
2005	38	12	02	0
2006	39	12	02	0
2007	40	12	02	0
2008	41	12	02	0
2009	42	12	02	0
2010	43	12	02	0
2011	44	12	02	0
2012	45	12	02	0
2013	46	12	02	0
2014	47	12	02	0
2015	48	12	02	0
2017	50	12	02	0
2018	51	12	02	0
2019	1	8	02	0
2020	2	8	02	0
2021	3	8	02	0
2022	4	8	02	0
2023	5	8	02	0
2024	6	8	02	0
2025	7	8	02	0
2026	8	8	02	0
2027	9	8	02	0
2028	10	8	02	0
2029	11	8	02	0
2030	12	8	02	0
2031	13	8	02	0
2032	14	8	02	0
2033	15	8	02	0
2034	16	8	02	0
2035	17	8	02	0
2036	18	8	02	0
2038	20	8	02	0
2039	21	8	02	0
2041	23	8	02	0
2042	24	8	02	0
2043	25	8	02	0
2045	27	8	02	0
2046	28	8	02	0
2047	29	8	02	0
2048	30	8	02	0
2049	31	8	02	0
2050	32	8	02	0
2051	33	8	02	0
2052	34	8	02	0
2053	35	8	02	0
2054	36	8	02	0
2055	38	8	02	0
2056	39	8	02	0
2057	40	8	02	0
2058	41	8	02	0
2059	42	8	02	0
2060	43	8	02	0
2061	44	8	02	0
2062	45	8	02	0
2063	46	8	02	0
2064	47	8	02	0
2065	48	8	02	0
2067	50	8	02	0
2068	51	8	02	0
2069	1	10	02	0
2070	2	10	02	0
2071	3	10	02	0
2072	4	10	02	0
2073	5	10	02	0
2074	6	10	02	0
2075	7	10	02	0
2076	8	10	02	0
2077	9	10	02	0
2078	10	10	02	0
2079	11	10	02	0
2080	12	10	02	0
2081	13	10	02	0
2082	14	10	02	0
2083	15	10	02	0
2084	16	10	02	0
2085	17	10	02	0
2086	18	10	02	0
2088	20	10	02	0
2089	21	10	02	0
2091	23	10	02	0
2092	24	10	02	0
2093	25	10	02	0
2095	27	10	02	0
2096	28	10	02	0
2044	26	8	02	9
1937	19	11	02	21
1987	19	12	02	21
1944	26	11	02	9
2097	29	10	02	0
2098	30	10	02	0
2099	31	10	02	0
2100	32	10	02	0
2101	33	10	02	0
2102	34	10	02	0
2103	35	10	02	0
2104	36	10	02	0
2105	38	10	02	0
2106	39	10	02	0
2107	40	10	02	0
2108	41	10	02	0
2109	42	10	02	0
2110	43	10	02	0
2111	44	10	02	0
2112	45	10	02	0
2113	46	10	02	0
2114	47	10	02	0
2115	48	10	02	0
2117	50	10	02	0
2118	51	10	02	0
2119	1	9	02	0
2120	2	9	02	0
2121	3	9	02	0
2122	4	9	02	0
2123	5	9	02	0
2124	6	9	02	0
2125	7	9	02	0
2126	8	9	02	0
2127	9	9	02	0
2128	10	9	02	0
2129	11	9	02	0
2130	12	9	02	0
2131	13	9	02	0
2132	14	9	02	0
2133	15	9	02	0
2134	16	9	02	0
2135	17	9	02	0
2136	18	9	02	0
2138	20	9	02	0
2139	21	9	02	0
2141	23	9	02	0
2142	24	9	02	0
2143	25	9	02	0
2145	27	9	02	0
2146	28	9	02	0
2147	29	9	02	0
2148	30	9	02	0
2149	31	9	02	0
2150	32	9	02	0
2151	33	9	02	0
2152	34	9	02	0
2153	35	9	02	0
2154	36	9	02	0
2155	38	9	02	0
2156	39	9	02	0
2157	40	9	02	0
2158	41	9	02	0
2159	42	9	02	0
2160	43	9	02	0
2161	44	9	02	0
2162	45	9	02	0
2163	46	9	02	0
2164	47	9	02	0
2165	48	9	02	0
2167	50	9	02	0
2168	51	9	02	0
2169	1	14	02	0
2170	2	14	02	0
2171	3	14	02	0
2172	4	14	02	0
2173	5	14	02	0
2174	6	14	02	0
2175	7	14	02	0
2176	8	14	02	0
2177	9	14	02	0
2178	10	14	02	0
2179	11	14	02	0
2180	12	14	02	0
2181	13	14	02	0
2182	14	14	02	0
2183	15	14	02	0
2184	16	14	02	0
2185	17	14	02	0
2186	18	14	02	0
2188	20	14	02	0
2189	21	14	02	0
2191	23	14	02	0
2192	24	14	02	0
2193	25	14	02	0
2195	27	14	02	0
2196	28	14	02	0
2198	30	14	02	0
2199	31	14	02	0
2200	32	14	02	0
2201	33	14	02	0
2202	34	14	02	0
2203	35	14	02	0
2204	36	14	02	0
2205	38	14	02	0
2206	39	14	02	0
2207	40	14	02	0
2208	41	14	02	0
2209	42	14	02	0
2210	43	14	02	0
2211	44	14	02	0
2212	45	14	02	0
2213	46	14	02	0
2215	48	14	02	0
2217	50	14	02	0
2218	51	14	02	0
2219	1	13	04	0
2220	2	13	04	0
2221	3	13	04	0
2222	4	13	04	0
2223	5	13	04	0
2224	6	13	04	0
2225	7	13	04	0
2226	8	13	04	0
2227	9	13	04	0
2228	10	13	04	0
2229	11	13	04	0
2230	12	13	04	0
2231	13	13	04	0
2232	14	13	04	0
2233	15	13	04	0
2234	16	13	04	0
2235	17	13	04	0
2236	18	13	04	0
2238	20	13	04	0
2239	21	13	04	0
2241	23	13	04	0
2242	24	13	04	0
2243	25	13	04	0
2245	27	13	04	0
2246	28	13	04	0
2247	29	13	04	0
2248	30	13	04	0
2249	31	13	04	0
2250	32	13	04	0
2251	33	13	04	0
2252	34	13	04	0
2253	35	13	04	0
2254	36	13	04	0
2255	38	13	04	0
2256	39	13	04	0
2257	40	13	04	0
2258	41	13	04	0
2259	42	13	04	0
2037	19	8	02	20
2194	26	14	02	10
2137	19	9	02	21
2214	47	14	02	5
2144	26	9	02	8
2260	43	13	04	0
2261	44	13	04	0
2262	45	13	04	0
2263	46	13	04	0
2265	48	13	04	0
2267	50	13	04	0
2268	51	13	04	0
2269	1	7	04	0
2270	2	7	04	0
2271	3	7	04	0
2272	4	7	04	0
2273	5	7	04	0
2274	6	7	04	0
2275	7	7	04	0
2276	8	7	04	0
2277	9	7	04	0
2278	10	7	04	0
2279	11	7	04	0
2280	12	7	04	0
2281	13	7	04	0
2282	14	7	04	0
2283	15	7	04	0
2284	16	7	04	0
2285	17	7	04	0
2286	18	7	04	0
2288	20	7	04	0
2289	21	7	04	0
2291	23	7	04	0
2292	24	7	04	0
2293	25	7	04	0
2295	27	7	04	0
2296	28	7	04	0
2297	29	7	04	0
2298	30	7	04	0
2299	31	7	04	0
2300	32	7	04	0
2301	33	7	04	0
2302	34	7	04	0
2303	35	7	04	0
2304	36	7	04	0
2305	38	7	04	0
2306	39	7	04	0
2307	40	7	04	0
2308	41	7	04	0
2309	42	7	04	0
2310	43	7	04	0
2311	44	7	04	0
2312	45	7	04	0
2313	46	7	04	0
2315	48	7	04	0
2317	50	7	04	0
2318	51	7	04	0
2319	1	11	04	0
2320	2	11	04	0
2321	3	11	04	0
2322	4	11	04	0
2323	5	11	04	0
2324	6	11	04	0
2325	7	11	04	0
2326	8	11	04	0
2327	9	11	04	0
2328	10	11	04	0
2329	11	11	04	0
2330	12	11	04	0
2331	13	11	04	0
2332	14	11	04	0
2333	15	11	04	0
2334	16	11	04	0
2335	17	11	04	0
2336	18	11	04	0
2338	20	11	04	0
2339	21	11	04	0
2341	23	11	04	0
2342	24	11	04	0
2343	25	11	04	0
2345	27	11	04	0
2346	28	11	04	0
2347	29	11	04	0
2348	30	11	04	0
2349	31	11	04	0
2350	32	11	04	0
2351	33	11	04	0
2352	34	11	04	0
2353	35	11	04	0
2354	36	11	04	0
2355	38	11	04	0
2356	39	11	04	0
2357	40	11	04	0
2359	42	11	04	0
2360	43	11	04	0
2361	44	11	04	0
2362	45	11	04	0
2363	46	11	04	0
2365	48	11	04	0
2367	50	11	04	0
2368	51	11	04	0
2369	1	12	04	0
2370	2	12	04	0
2371	3	12	04	0
2372	4	12	04	0
2373	5	12	04	0
2374	6	12	04	0
2375	7	12	04	0
2376	8	12	04	0
2377	9	12	04	0
2378	10	12	04	0
2379	11	12	04	0
2380	12	12	04	0
2381	13	12	04	0
2382	14	12	04	0
2383	15	12	04	0
2384	16	12	04	0
2385	17	12	04	0
2386	18	12	04	0
2388	20	12	04	0
2389	21	12	04	0
2391	23	12	04	0
2392	24	12	04	0
2393	25	12	04	0
2395	27	12	04	0
2396	28	12	04	0
2397	29	12	04	0
2398	30	12	04	0
2399	31	12	04	0
2400	32	12	04	0
2401	33	12	04	0
2402	34	12	04	0
2403	35	12	04	0
2404	36	12	04	0
2405	38	12	04	0
2406	39	12	04	0
2407	40	12	04	0
2408	41	12	04	0
2409	42	12	04	0
2410	43	12	04	0
2411	44	12	04	0
2412	45	12	04	0
2413	46	12	04	0
2415	48	12	04	0
2417	50	12	04	0
2418	51	12	04	0
2419	1	8	04	0
2420	2	8	04	0
2421	3	8	04	0
2294	26	7	04	10
2287	19	7	04	20
2337	19	11	04	21
2314	47	7	04	35
2394	26	12	04	10
2364	47	11	04	35
2414	47	12	04	35
2264	47	13	04	35
2422	4	8	04	0
2423	5	8	04	0
2424	6	8	04	0
2425	7	8	04	0
2426	8	8	04	0
2427	9	8	04	0
2428	10	8	04	0
2429	11	8	04	0
2430	12	8	04	0
2431	13	8	04	0
2432	14	8	04	0
2433	15	8	04	0
2434	16	8	04	0
2435	17	8	04	0
2436	18	8	04	0
2438	20	8	04	0
2439	21	8	04	0
2441	23	8	04	0
2442	24	8	04	0
2443	25	8	04	0
2445	27	8	04	0
2446	28	8	04	0
2447	29	8	04	0
2448	30	8	04	0
2449	31	8	04	0
2450	32	8	04	0
2451	33	8	04	0
2452	34	8	04	0
2453	35	8	04	0
2454	36	8	04	0
2455	38	8	04	0
2456	39	8	04	0
2457	40	8	04	0
2458	41	8	04	0
2459	42	8	04	0
2460	43	8	04	0
2461	44	8	04	0
2462	45	8	04	0
2463	46	8	04	0
2465	48	8	04	0
2467	50	8	04	0
2468	51	8	04	0
2469	1	10	04	0
2470	2	10	04	0
2471	3	10	04	0
2472	4	10	04	0
2473	5	10	04	0
2474	6	10	04	0
2475	7	10	04	0
2476	8	10	04	0
2477	9	10	04	0
2478	10	10	04	0
2479	11	10	04	0
2480	12	10	04	0
2481	13	10	04	0
2482	14	10	04	0
2483	15	10	04	0
2484	16	10	04	0
2485	17	10	04	0
2486	18	10	04	0
2488	20	10	04	0
2489	21	10	04	0
2491	23	10	04	0
2492	24	10	04	0
2493	25	10	04	0
2495	27	10	04	0
2496	28	10	04	0
2497	29	10	04	0
2498	30	10	04	0
2499	31	10	04	0
2500	32	10	04	0
2501	33	10	04	0
2502	34	10	04	0
2503	35	10	04	0
2504	36	10	04	0
2505	38	10	04	0
2506	39	10	04	0
2507	40	10	04	0
2508	41	10	04	0
2509	42	10	04	0
2510	43	10	04	0
2511	44	10	04	0
2512	45	10	04	0
2513	46	10	04	0
2515	48	10	04	0
2517	50	10	04	0
2518	51	10	04	0
2520	2	9	04	0
2521	3	9	04	0
2522	4	9	04	0
2523	5	9	04	0
2524	6	9	04	0
2525	7	9	04	0
2526	8	9	04	0
2527	9	9	04	0
2528	10	9	04	0
2529	11	9	04	0
2530	12	9	04	0
2531	13	9	04	0
2532	14	9	04	0
2533	15	9	04	0
2534	16	9	04	0
2535	17	9	04	0
2536	18	9	04	0
2538	20	9	04	0
2539	21	9	04	0
2541	23	9	04	0
2542	24	9	04	0
2543	25	9	04	0
2545	27	9	04	0
2546	28	9	04	0
2547	29	9	04	0
2548	30	9	04	0
2549	31	9	04	0
2550	32	9	04	0
2551	33	9	04	0
2552	34	9	04	0
2553	35	9	04	0
2554	36	9	04	0
2555	38	9	04	0
2556	39	9	04	0
2557	40	9	04	0
2558	41	9	04	0
2559	42	9	04	0
2560	43	9	04	0
2561	44	9	04	0
2562	45	9	04	0
2563	46	9	04	0
2565	48	9	04	0
2567	50	9	04	0
2568	51	9	04	0
2569	1	14	04	0
2570	2	14	04	0
2571	3	14	04	0
2572	4	14	04	0
2573	5	14	04	0
2574	6	14	04	0
2575	7	14	04	0
2576	8	14	04	0
2577	9	14	04	0
2578	10	14	04	0
2579	11	14	04	0
2580	12	14	04	0
2581	13	14	04	0
2582	14	14	04	0
2583	15	14	04	0
2464	47	8	04	35
2494	26	10	04	10
2537	19	9	04	21
2487	19	10	04	21
2564	47	9	04	35
2514	47	10	04	35
2584	16	14	04	0
2585	17	14	04	0
2586	18	14	04	0
2588	20	14	04	0
2589	21	14	04	0
2591	23	14	04	0
2592	24	14	04	0
2593	25	14	04	0
2595	27	14	04	0
2596	28	14	04	0
2597	29	14	04	0
2598	30	14	04	0
2599	31	14	04	0
2600	32	14	04	0
2601	33	14	04	0
2602	34	14	04	0
2603	35	14	04	0
2604	36	14	04	0
2605	38	14	04	0
2606	39	14	04	0
2607	40	14	04	0
2608	41	14	04	0
2609	42	14	04	0
2610	43	14	04	0
2611	44	14	04	0
2612	45	14	04	0
2613	46	14	04	0
2615	48	14	04	0
2617	50	14	04	0
2618	51	14	04	0
2619	1	13	06	0
2620	2	13	06	0
2621	3	13	06	0
2622	4	13	06	0
2623	5	13	06	0
2624	6	13	06	0
2625	7	13	06	0
2626	8	13	06	0
2627	9	13	06	0
2628	10	13	06	0
2629	11	13	06	0
2630	12	13	06	0
2631	13	13	06	0
2632	14	13	06	0
2633	15	13	06	0
2634	16	13	06	0
2635	17	13	06	0
2636	18	13	06	0
2638	20	13	06	0
2639	21	13	06	0
2641	23	13	06	0
2642	24	13	06	0
2643	25	13	06	0
2645	27	13	06	0
2646	28	13	06	0
2647	29	13	06	0
2648	30	13	06	0
2649	31	13	06	0
2650	32	13	06	0
2651	33	13	06	0
2652	34	13	06	0
2653	35	13	06	0
2654	36	13	06	0
2655	38	13	06	0
2656	39	13	06	0
2657	40	13	06	0
2658	41	13	06	0
2659	42	13	06	0
2660	43	13	06	0
2661	44	13	06	0
2662	45	13	06	0
2663	46	13	06	0
2664	47	13	06	0
2665	48	13	06	0
2667	50	13	06	0
2668	51	13	06	0
2669	1	7	06	0
2670	2	7	06	0
2671	3	7	06	0
2672	4	7	06	0
2673	5	7	06	0
2674	6	7	06	0
2675	7	7	06	0
2676	8	7	06	0
2677	9	7	06	0
2678	10	7	06	0
2680	12	7	06	0
2681	13	7	06	0
2682	14	7	06	0
2683	15	7	06	0
2684	16	7	06	0
2685	17	7	06	0
2686	18	7	06	0
2688	20	7	06	0
2689	21	7	06	0
2691	23	7	06	0
2692	24	7	06	0
2693	25	7	06	0
2694	26	7	06	0
2695	27	7	06	0
2696	28	7	06	0
2697	29	7	06	0
2698	30	7	06	0
2699	31	7	06	0
2700	32	7	06	0
2701	33	7	06	0
2702	34	7	06	0
2703	35	7	06	0
2704	36	7	06	0
2705	38	7	06	0
2706	39	7	06	0
2707	40	7	06	0
2708	41	7	06	0
2709	42	7	06	0
2710	43	7	06	0
2711	44	7	06	0
2712	45	7	06	0
2713	46	7	06	0
2714	47	7	06	0
2715	48	7	06	0
2717	50	7	06	0
2718	51	7	06	0
2719	1	11	06	0
2720	2	11	06	0
2721	3	11	06	0
2722	4	11	06	0
2723	5	11	06	0
2724	6	11	06	0
2725	7	11	06	0
2726	8	11	06	0
2727	9	11	06	0
2728	10	11	06	0
2729	11	11	06	0
2730	12	11	06	0
2731	13	11	06	0
2732	14	11	06	0
2733	15	11	06	0
2734	16	11	06	0
2735	17	11	06	0
2736	18	11	06	0
2738	20	11	06	0
2739	21	11	06	0
2741	23	11	06	0
2742	24	11	06	0
2743	25	11	06	0
2744	26	11	06	0
2745	27	11	06	0
2687	19	7	06	22
2587	19	14	04	22
2594	26	14	04	5
2614	47	14	04	35
2737	19	11	06	21
2746	28	11	06	0
2747	29	11	06	0
2748	30	11	06	0
2749	31	11	06	0
2750	32	11	06	0
2751	33	11	06	0
2752	34	11	06	0
2753	35	11	06	0
2754	36	11	06	0
2755	38	11	06	0
2756	39	11	06	0
2757	40	11	06	0
2758	41	11	06	0
2759	42	11	06	0
2760	43	11	06	0
2761	44	11	06	0
2762	45	11	06	0
2763	46	11	06	0
2764	47	11	06	0
2765	48	11	06	0
2767	50	11	06	0
2768	51	11	06	0
2769	1	12	06	0
2770	2	12	06	0
2771	3	12	06	0
2772	4	12	06	0
2773	5	12	06	0
2774	6	12	06	0
2775	7	12	06	0
2776	8	12	06	0
2777	9	12	06	0
2778	10	12	06	0
2779	11	12	06	0
2780	12	12	06	0
2781	13	12	06	0
2782	14	12	06	0
2783	15	12	06	0
2784	16	12	06	0
2785	17	12	06	0
2786	18	12	06	0
2788	20	12	06	0
2789	21	12	06	0
2791	23	12	06	0
2792	24	12	06	0
2793	25	12	06	0
2794	26	12	06	0
2795	27	12	06	0
2796	28	12	06	0
2797	29	12	06	0
2798	30	12	06	0
2799	31	12	06	0
2800	32	12	06	0
2801	33	12	06	0
2802	34	12	06	0
2803	35	12	06	0
2804	36	12	06	0
2805	38	12	06	0
2806	39	12	06	0
2807	40	12	06	0
2808	41	12	06	0
2809	42	12	06	0
2810	43	12	06	0
2811	44	12	06	0
2812	45	12	06	0
2813	46	12	06	0
2814	47	12	06	0
2815	48	12	06	0
2817	50	12	06	0
2818	51	12	06	0
2819	1	8	06	0
2820	2	8	06	0
2821	3	8	06	0
2822	4	8	06	0
2823	5	8	06	0
2824	6	8	06	0
2825	7	8	06	0
2826	8	8	06	0
2827	9	8	06	0
2828	10	8	06	0
2829	11	8	06	0
2830	12	8	06	0
2831	13	8	06	0
2832	14	8	06	0
2833	15	8	06	0
2834	16	8	06	0
2835	17	8	06	0
2836	18	8	06	0
2838	20	8	06	0
2839	21	8	06	0
2841	23	8	06	0
2842	24	8	06	0
2843	25	8	06	0
2844	26	8	06	0
2845	27	8	06	0
2846	28	8	06	0
2847	29	8	06	0
2848	30	8	06	0
2849	31	8	06	0
2850	32	8	06	0
2851	33	8	06	0
2852	34	8	06	0
2853	35	8	06	0
2854	36	8	06	0
2855	38	8	06	0
2856	39	8	06	0
2857	40	8	06	0
2858	41	8	06	0
2859	42	8	06	0
2860	43	8	06	0
2861	44	8	06	0
2862	45	8	06	0
2863	46	8	06	0
2864	47	8	06	0
2865	48	8	06	0
2867	50	8	06	0
2868	51	8	06	0
2869	1	10	06	0
2870	2	10	06	0
2871	3	10	06	0
2872	4	10	06	0
2873	5	10	06	0
2874	6	10	06	0
2875	7	10	06	0
2876	8	10	06	0
2877	9	10	06	0
2878	10	10	06	0
2879	11	10	06	0
2880	12	10	06	0
2881	13	10	06	0
2882	14	10	06	0
2883	15	10	06	0
2884	16	10	06	0
2885	17	10	06	0
2886	18	10	06	0
2888	20	10	06	0
2889	21	10	06	0
2891	23	10	06	0
2892	24	10	06	0
2893	25	10	06	0
2894	26	10	06	0
2895	27	10	06	0
2896	28	10	06	0
2897	29	10	06	0
2898	30	10	06	0
2899	31	10	06	0
2900	32	10	06	0
2901	33	10	06	0
2902	34	10	06	0
2903	35	10	06	0
2904	36	10	06	0
2905	38	10	06	0
2906	39	10	06	0
2787	19	12	06	21
2887	19	10	06	21
2907	40	10	06	0
2908	41	10	06	0
2909	42	10	06	0
2910	43	10	06	0
2911	44	10	06	0
2912	45	10	06	0
2913	46	10	06	0
2914	47	10	06	0
2915	48	10	06	0
2917	50	10	06	0
2918	51	10	06	0
2919	1	9	06	0
2920	2	9	06	0
2921	3	9	06	0
2922	4	9	06	0
2923	5	9	06	0
2924	6	9	06	0
2925	7	9	06	0
2926	8	9	06	0
2927	9	9	06	0
2928	10	9	06	0
2929	11	9	06	0
2930	12	9	06	0
2931	13	9	06	0
2932	14	9	06	0
2933	15	9	06	0
2934	16	9	06	0
2935	17	9	06	0
2936	18	9	06	0
2938	20	9	06	0
2939	21	9	06	0
2941	23	9	06	0
2942	24	9	06	0
2943	25	9	06	0
2944	26	9	06	0
2945	27	9	06	0
2946	28	9	06	0
2947	29	9	06	0
2948	30	9	06	0
2949	31	9	06	0
2950	32	9	06	0
2951	33	9	06	0
2952	34	9	06	0
2953	35	9	06	0
2954	36	9	06	0
2955	38	9	06	0
2956	39	9	06	0
2957	40	9	06	0
2958	41	9	06	0
2959	42	9	06	0
2960	43	9	06	0
2961	44	9	06	0
2962	45	9	06	0
2963	46	9	06	0
2964	47	9	06	0
2965	48	9	06	0
2967	50	9	06	0
2968	51	9	06	0
2969	1	14	06	0
2970	2	14	06	0
2971	3	14	06	0
2972	4	14	06	0
2973	5	14	06	0
2974	6	14	06	0
2975	7	14	06	0
2976	8	14	06	0
2977	9	14	06	0
2978	10	14	06	0
2979	11	14	06	0
2980	12	14	06	0
2981	13	14	06	0
2982	14	14	06	0
2983	15	14	06	0
2984	16	14	06	0
2985	17	14	06	0
2986	18	14	06	0
2988	20	14	06	0
2989	21	14	06	0
2991	23	14	06	0
2992	24	14	06	0
2993	25	14	06	0
2994	26	14	06	0
2995	27	14	06	0
2996	28	14	06	0
2997	29	14	06	0
2998	30	14	06	0
3000	32	14	06	0
3001	33	14	06	0
3002	34	14	06	0
3003	35	14	06	0
3004	36	14	06	0
3005	38	14	06	0
3006	39	14	06	0
3007	40	14	06	0
3008	41	14	06	0
3009	42	14	06	0
3010	43	14	06	0
3011	44	14	06	0
3012	45	14	06	0
3013	46	14	06	0
3014	47	14	06	0
3015	48	14	06	0
3017	50	14	06	0
3018	51	14	06	0
3019	1	13	08	0
3020	2	13	08	0
3021	3	13	08	0
3022	4	13	08	0
3023	5	13	08	0
3024	6	13	08	0
3025	7	13	08	0
3026	8	13	08	0
3027	9	13	08	0
3028	10	13	08	0
3029	11	13	08	0
3030	12	13	08	0
3031	13	13	08	0
3032	14	13	08	0
3033	15	13	08	0
3034	16	13	08	0
3035	17	13	08	0
3036	18	13	08	0
3038	20	13	08	0
3039	21	13	08	0
3041	23	13	08	0
3042	24	13	08	0
3043	25	13	08	0
3045	27	13	08	0
3046	28	13	08	0
3047	29	13	08	0
3048	30	13	08	0
3049	31	13	08	0
3050	32	13	08	0
3051	33	13	08	0
3052	34	13	08	0
3053	35	13	08	0
3054	36	13	08	0
3055	38	13	08	0
3056	39	13	08	0
3057	40	13	08	0
3058	41	13	08	0
3059	42	13	08	0
3060	43	13	08	0
3061	44	13	08	0
3062	45	13	08	0
3063	46	13	08	0
3064	47	13	08	0
3065	48	13	08	0
3067	50	13	08	0
3068	51	13	08	0
3069	1	7	08	0
3040	22	13	08	100
2987	19	14	06	22
2937	19	9	06	21
3070	2	7	08	0
3071	3	7	08	0
3072	4	7	08	0
3073	5	7	08	0
3074	6	7	08	0
3075	7	7	08	0
3076	8	7	08	0
3077	9	7	08	0
3078	10	7	08	0
3079	11	7	08	0
3080	12	7	08	0
3081	13	7	08	0
3082	14	7	08	0
3083	15	7	08	0
3084	16	7	08	0
3085	17	7	08	0
3086	18	7	08	0
3088	20	7	08	0
3089	21	7	08	0
3091	23	7	08	0
3092	24	7	08	0
3093	25	7	08	0
3094	26	7	08	0
3095	27	7	08	0
3096	28	7	08	0
3097	29	7	08	0
3098	30	7	08	0
3099	31	7	08	0
3100	32	7	08	0
3101	33	7	08	0
3102	34	7	08	0
3103	35	7	08	0
3104	36	7	08	0
3105	38	7	08	0
3106	39	7	08	0
3107	40	7	08	0
3108	41	7	08	0
3109	42	7	08	0
3110	43	7	08	0
3111	44	7	08	0
3112	45	7	08	0
3113	46	7	08	0
3114	47	7	08	0
3115	48	7	08	0
3117	50	7	08	0
3118	51	7	08	0
3119	1	11	08	0
3120	2	11	08	0
3121	3	11	08	0
3122	4	11	08	0
3123	5	11	08	0
3124	6	11	08	0
3125	7	11	08	0
3126	8	11	08	0
3127	9	11	08	0
3128	10	11	08	0
3129	11	11	08	0
3130	12	11	08	0
3131	13	11	08	0
3132	14	11	08	0
3133	15	11	08	0
3134	16	11	08	0
3135	17	11	08	0
3136	18	11	08	0
3138	20	11	08	0
3139	21	11	08	0
3141	23	11	08	0
3142	24	11	08	0
3143	25	11	08	0
3144	26	11	08	0
3145	27	11	08	0
3146	28	11	08	0
3147	29	11	08	0
3148	30	11	08	0
3149	31	11	08	0
3150	32	11	08	0
3151	33	11	08	0
3152	34	11	08	0
3153	35	11	08	0
3154	36	11	08	0
3155	38	11	08	0
3156	39	11	08	0
3157	40	11	08	0
3158	41	11	08	0
3160	43	11	08	0
3161	44	11	08	0
3162	45	11	08	0
3163	46	11	08	0
3164	47	11	08	0
3165	48	11	08	0
3167	50	11	08	0
3168	51	11	08	0
3169	1	12	08	0
3170	2	12	08	0
3171	3	12	08	0
3172	4	12	08	0
3173	5	12	08	0
3174	6	12	08	0
3175	7	12	08	0
3176	8	12	08	0
3177	9	12	08	0
3178	10	12	08	0
3179	11	12	08	0
3180	12	12	08	0
3181	13	12	08	0
3182	14	12	08	0
3183	15	12	08	0
3184	16	12	08	0
3185	17	12	08	0
3186	18	12	08	0
3188	20	12	08	0
3189	21	12	08	0
3191	23	12	08	0
3192	24	12	08	0
3193	25	12	08	0
3194	26	12	08	0
3195	27	12	08	0
3196	28	12	08	0
3197	29	12	08	0
3198	30	12	08	0
3199	31	12	08	0
3200	32	12	08	0
3201	33	12	08	0
3202	34	12	08	0
3203	35	12	08	0
3204	36	12	08	0
3205	38	12	08	0
3206	39	12	08	0
3207	40	12	08	0
3208	41	12	08	0
3209	42	12	08	0
3210	43	12	08	0
3211	44	12	08	0
3212	45	12	08	0
3213	46	12	08	0
3214	47	12	08	0
3215	48	12	08	0
3217	50	12	08	0
3218	51	12	08	0
3219	1	8	08	0
3220	2	8	08	0
3221	3	8	08	0
3222	4	8	08	0
3223	5	8	08	0
3224	6	8	08	0
3225	7	8	08	0
3226	8	8	08	0
3227	9	8	08	0
3228	10	8	08	0
3229	11	8	08	0
3230	12	8	08	0
3231	13	8	08	0
3232	14	8	08	0
3233	15	8	08	0
3234	16	8	08	0
3235	17	8	08	0
3236	18	8	08	0
3238	20	8	08	0
3239	21	8	08	0
3241	23	8	08	0
3242	24	8	08	0
3243	25	8	08	0
3244	26	8	08	0
3245	27	8	08	0
3246	28	8	08	0
3247	29	8	08	0
3248	30	8	08	0
3249	31	8	08	0
3250	32	8	08	0
3251	33	8	08	0
3252	34	8	08	0
3253	35	8	08	0
3254	36	8	08	0
3255	38	8	08	0
3256	39	8	08	0
3257	40	8	08	0
3258	41	8	08	0
3259	42	8	08	0
3260	43	8	08	0
3261	44	8	08	0
3262	45	8	08	0
3263	46	8	08	0
3264	47	8	08	0
3265	48	8	08	0
3267	50	8	08	0
3268	51	8	08	0
3269	1	10	08	0
3270	2	10	08	0
3271	3	10	08	0
3272	4	10	08	0
3273	5	10	08	0
3274	6	10	08	0
3275	7	10	08	0
3276	8	10	08	0
3277	9	10	08	0
3278	10	10	08	0
3279	11	10	08	0
3280	12	10	08	0
3281	13	10	08	0
3282	14	10	08	0
3283	15	10	08	0
3284	16	10	08	0
3285	17	10	08	0
3286	18	10	08	0
3288	20	10	08	0
3289	21	10	08	0
3291	23	10	08	0
3292	24	10	08	0
3293	25	10	08	0
3294	26	10	08	0
3295	27	10	08	0
3296	28	10	08	0
3297	29	10	08	0
3298	30	10	08	0
3299	31	10	08	0
3300	32	10	08	0
3301	33	10	08	0
3302	34	10	08	0
3303	35	10	08	0
3304	36	10	08	0
3305	38	10	08	0
3306	39	10	08	0
3307	40	10	08	0
3308	41	10	08	0
3309	42	10	08	0
3310	43	10	08	0
3311	44	10	08	0
3312	45	10	08	0
3313	46	10	08	0
3314	47	10	08	0
3315	48	10	08	0
3317	50	10	08	0
3318	51	10	08	0
3319	1	9	08	0
3321	3	9	08	0
3322	4	9	08	0
3323	5	9	08	0
3324	6	9	08	0
3325	7	9	08	0
3326	8	9	08	0
3327	9	9	08	0
3328	10	9	08	0
3329	11	9	08	0
3330	12	9	08	0
3331	13	9	08	0
3332	14	9	08	0
3333	15	9	08	0
3334	16	9	08	0
3335	17	9	08	0
3336	18	9	08	0
3338	20	9	08	0
3339	21	9	08	0
3341	23	9	08	0
3342	24	9	08	0
3343	25	9	08	0
3344	26	9	08	0
3345	27	9	08	0
3346	28	9	08	0
3347	29	9	08	0
3348	30	9	08	0
3349	31	9	08	0
3350	32	9	08	0
3351	33	9	08	0
3352	34	9	08	0
3353	35	9	08	0
3354	36	9	08	0
3355	38	9	08	0
3356	39	9	08	0
3357	40	9	08	0
3358	41	9	08	0
3359	42	9	08	0
3360	43	9	08	0
3361	44	9	08	0
3362	45	9	08	0
3363	46	9	08	0
3364	47	9	08	0
3365	48	9	08	0
3367	50	9	08	0
3368	51	9	08	0
3369	1	14	08	0
3370	2	14	08	0
3371	3	14	08	0
3372	4	14	08	0
3373	5	14	08	0
3374	6	14	08	0
3375	7	14	08	0
3376	8	14	08	0
3377	9	14	08	0
3378	10	14	08	0
3379	11	14	08	0
3380	12	14	08	0
3381	13	14	08	0
3382	14	14	08	0
3383	15	14	08	0
3384	16	14	08	0
3385	17	14	08	0
3386	18	14	08	0
3388	20	14	08	0
3389	21	14	08	0
3391	23	14	08	0
3392	24	14	08	0
3387	19	14	08	22
3337	19	9	08	21
3287	19	10	08	21
3393	25	14	08	0
3394	26	14	08	0
3395	27	14	08	0
3396	28	14	08	0
3397	29	14	08	0
3398	30	14	08	0
3399	31	14	08	0
3400	32	14	08	0
3401	33	14	08	0
3402	34	14	08	0
3403	35	14	08	0
3404	36	14	08	0
3405	38	14	08	0
3406	39	14	08	0
3407	40	14	08	0
3408	41	14	08	0
3409	42	14	08	0
3410	43	14	08	0
3411	44	14	08	0
3412	45	14	08	0
3413	46	14	08	0
3414	47	14	08	0
3415	48	14	08	0
3417	50	14	08	0
3418	51	14	08	0
3419	1	13	10	0
3420	2	13	10	0
3421	3	13	10	0
3422	4	13	10	0
3423	5	13	10	0
3424	6	13	10	0
3425	7	13	10	0
3426	8	13	10	0
3427	9	13	10	0
3428	10	13	10	0
3429	11	13	10	0
3430	12	13	10	0
3431	13	13	10	0
3432	14	13	10	0
3433	15	13	10	0
3434	16	13	10	0
3435	17	13	10	0
3436	18	13	10	0
3438	20	13	10	0
3439	21	13	10	0
3441	23	13	10	0
3442	24	13	10	0
3443	25	13	10	0
3445	27	13	10	0
3446	28	13	10	0
3447	29	13	10	0
3448	30	13	10	0
3449	31	13	10	0
3450	32	13	10	0
3451	33	13	10	0
3452	34	13	10	0
3453	35	13	10	0
3454	36	13	10	0
3455	38	13	10	0
3456	39	13	10	0
3457	40	13	10	0
3458	41	13	10	0
3459	42	13	10	0
3460	43	13	10	0
3461	44	13	10	0
3462	45	13	10	0
3463	46	13	10	0
3464	47	13	10	0
3465	48	13	10	0
3467	50	13	10	0
3468	51	13	10	0
3469	1	7	10	0
3470	2	7	10	0
3471	3	7	10	0
3472	4	7	10	0
3473	5	7	10	0
3474	6	7	10	0
3475	7	7	10	0
3476	8	7	10	0
3477	9	7	10	0
3478	10	7	10	0
3479	11	7	10	0
3481	13	7	10	0
3482	14	7	10	0
3483	15	7	10	0
3484	16	7	10	0
3485	17	7	10	0
3486	18	7	10	0
3488	20	7	10	0
3489	21	7	10	0
3491	23	7	10	0
3492	24	7	10	0
3493	25	7	10	0
3494	26	7	10	0
3495	27	7	10	0
3496	28	7	10	0
3497	29	7	10	0
3498	30	7	10	0
3499	31	7	10	0
3500	32	7	10	0
3501	33	7	10	0
3502	34	7	10	0
3503	35	7	10	0
3504	36	7	10	0
3505	38	7	10	0
3506	39	7	10	0
3507	40	7	10	0
3508	41	7	10	0
3509	42	7	10	0
3510	43	7	10	0
3511	44	7	10	0
3512	45	7	10	0
3513	46	7	10	0
3514	47	7	10	0
3515	48	7	10	0
3517	50	7	10	0
3518	51	7	10	0
3519	1	11	10	0
3520	2	11	10	0
3521	3	11	10	0
3522	4	11	10	0
3523	5	11	10	0
3524	6	11	10	0
3525	7	11	10	0
3526	8	11	10	0
3527	9	11	10	0
3528	10	11	10	0
3529	11	11	10	0
3530	12	11	10	0
3531	13	11	10	0
3532	14	11	10	0
3533	15	11	10	0
3534	16	11	10	0
3535	17	11	10	0
3536	18	11	10	0
3538	20	11	10	0
3539	21	11	10	0
3541	23	11	10	0
3542	24	11	10	0
3543	25	11	10	0
3544	26	11	10	0
3545	27	11	10	0
3546	28	11	10	0
3547	29	11	10	0
3548	30	11	10	0
3549	31	11	10	0
3550	32	11	10	0
3551	33	11	10	0
3552	34	11	10	0
3553	35	11	10	0
3554	36	11	10	0
3440	22	13	10	100
3487	19	7	10	20
3537	19	11	10	20
3555	38	11	10	0
3556	39	11	10	0
3557	40	11	10	0
3558	41	11	10	0
3559	42	11	10	0
3560	43	11	10	0
3561	44	11	10	0
3562	45	11	10	0
3563	46	11	10	0
3564	47	11	10	0
3565	48	11	10	0
3567	50	11	10	0
3568	51	11	10	0
3569	1	12	10	0
3570	2	12	10	0
3571	3	12	10	0
3572	4	12	10	0
3573	5	12	10	0
3574	6	12	10	0
3575	7	12	10	0
3576	8	12	10	0
3577	9	12	10	0
3578	10	12	10	0
3579	11	12	10	0
3580	12	12	10	0
3581	13	12	10	0
3582	14	12	10	0
3583	15	12	10	0
3584	16	12	10	0
3585	17	12	10	0
3586	18	12	10	0
3588	20	12	10	0
3589	21	12	10	0
3591	23	12	10	0
3592	24	12	10	0
3593	25	12	10	0
3594	26	12	10	0
3595	27	12	10	0
3596	28	12	10	0
3597	29	12	10	0
3598	30	12	10	0
3599	31	12	10	0
3600	32	12	10	0
3601	33	12	10	0
3602	34	12	10	0
3603	35	12	10	0
3604	36	12	10	0
3605	38	12	10	0
3606	39	12	10	0
3607	40	12	10	0
3608	41	12	10	0
3609	42	12	10	0
3610	43	12	10	0
3611	44	12	10	0
3612	45	12	10	0
3613	46	12	10	0
3614	47	12	10	0
3615	48	12	10	0
3617	50	12	10	0
3618	51	12	10	0
3619	1	8	10	0
3620	2	8	10	0
3621	3	8	10	0
3622	4	8	10	0
3623	5	8	10	0
3624	6	8	10	0
3625	7	8	10	0
3626	8	8	10	0
3627	9	8	10	0
3628	10	8	10	0
3629	11	8	10	0
3630	12	8	10	0
3631	13	8	10	0
3632	14	8	10	0
3633	15	8	10	0
3634	16	8	10	0
3635	17	8	10	0
3636	18	8	10	0
3638	20	8	10	0
3639	21	8	10	0
3641	23	8	10	0
3642	24	8	10	0
3643	25	8	10	0
3644	26	8	10	0
3645	27	8	10	0
3646	28	8	10	0
3647	29	8	10	0
3648	30	8	10	0
3649	31	8	10	0
3650	32	8	10	0
3651	33	8	10	0
3652	34	8	10	0
3653	35	8	10	0
3654	36	8	10	0
3655	38	8	10	0
3656	39	8	10	0
3657	40	8	10	0
3658	41	8	10	0
3659	42	8	10	0
3660	43	8	10	0
3661	44	8	10	0
3662	45	8	10	0
3663	46	8	10	0
3664	47	8	10	0
3665	48	8	10	0
3667	50	8	10	0
3668	51	8	10	0
3669	1	10	10	0
3670	2	10	10	0
3671	3	10	10	0
3672	4	10	10	0
3673	5	10	10	0
3674	6	10	10	0
3675	7	10	10	0
3676	8	10	10	0
3677	9	10	10	0
3678	10	10	10	0
3679	11	10	10	0
3680	12	10	10	0
3681	13	10	10	0
3682	14	10	10	0
3683	15	10	10	0
3684	16	10	10	0
3685	17	10	10	0
3686	18	10	10	0
3688	20	10	10	0
3689	21	10	10	0
3691	23	10	10	0
3692	24	10	10	0
3693	25	10	10	0
3694	26	10	10	0
3695	27	10	10	0
3696	28	10	10	0
3697	29	10	10	0
3698	30	10	10	0
3699	31	10	10	0
3700	32	10	10	0
3701	33	10	10	0
3702	34	10	10	0
3703	35	10	10	0
3704	36	10	10	0
3705	38	10	10	0
3706	39	10	10	0
3707	40	10	10	0
3708	41	10	10	0
3709	42	10	10	0
3710	43	10	10	0
3711	44	10	10	0
3712	45	10	10	0
3713	46	10	10	0
3714	47	10	10	0
3715	48	10	10	0
3587	19	12	10	19
3687	19	10	10	20
3717	50	10	10	0
3718	51	10	10	0
3719	1	9	10	0
3720	2	9	10	0
3721	3	9	10	0
3722	4	9	10	0
3723	5	9	10	0
3724	6	9	10	0
3725	7	9	10	0
3726	8	9	10	0
3727	9	9	10	0
3728	10	9	10	0
3729	11	9	10	0
3730	12	9	10	0
3731	13	9	10	0
3732	14	9	10	0
3733	15	9	10	0
3734	16	9	10	0
3735	17	9	10	0
3736	18	9	10	0
3738	20	9	10	0
3739	21	9	10	0
3741	23	9	10	0
3742	24	9	10	0
3743	25	9	10	0
3744	26	9	10	0
3745	27	9	10	0
3746	28	9	10	0
3747	29	9	10	0
3748	30	9	10	0
3749	31	9	10	0
3750	32	9	10	0
3751	33	9	10	0
3752	34	9	10	0
3753	35	9	10	0
3754	36	9	10	0
3755	38	9	10	0
3756	39	9	10	0
3757	40	9	10	0
3758	41	9	10	0
3759	42	9	10	0
3760	43	9	10	0
3761	44	9	10	0
3762	45	9	10	0
3763	46	9	10	0
3764	47	9	10	0
3765	48	9	10	0
3767	50	9	10	0
3768	51	9	10	0
3769	1	14	10	0
3770	2	14	10	0
3771	3	14	10	0
3772	4	14	10	0
3773	5	14	10	0
3774	6	14	10	0
3775	7	14	10	0
3776	8	14	10	0
3777	9	14	10	0
3778	10	14	10	0
3779	11	14	10	0
3780	12	14	10	0
3781	13	14	10	0
3782	14	14	10	0
3783	15	14	10	0
3784	16	14	10	0
3785	17	14	10	0
3786	18	14	10	0
3788	20	14	10	0
3789	21	14	10	0
3791	23	14	10	0
3792	24	14	10	0
3793	25	14	10	0
3794	26	14	10	0
3795	27	14	10	0
3796	28	14	10	0
3797	29	14	10	0
3798	30	14	10	0
3799	31	14	10	0
3801	33	14	10	0
3802	34	14	10	0
3803	35	14	10	0
3804	36	14	10	0
3805	38	14	10	0
3806	39	14	10	0
3807	40	14	10	0
3808	41	14	10	0
3809	42	14	10	0
3810	43	14	10	0
3811	44	14	10	0
3812	45	14	10	0
3813	46	14	10	0
3814	47	14	10	0
3815	48	14	10	0
3817	50	14	10	0
3818	51	14	10	0
3819	1	13	12	0
3820	2	13	12	0
3821	3	13	12	0
3822	4	13	12	0
3823	5	13	12	0
3824	6	13	12	0
3825	7	13	12	0
3826	8	13	12	0
3827	9	13	12	0
3828	10	13	12	0
3829	11	13	12	0
3830	12	13	12	0
3831	13	13	12	0
3832	14	13	12	0
3833	15	13	12	0
3834	16	13	12	0
3835	17	13	12	0
3836	18	13	12	0
3838	20	13	12	0
3839	21	13	12	0
3841	23	13	12	0
3842	24	13	12	0
3843	25	13	12	0
3845	27	13	12	0
3846	28	13	12	0
3847	29	13	12	0
3848	30	13	12	0
3849	31	13	12	0
3850	32	13	12	0
3851	33	13	12	0
3852	34	13	12	0
3853	35	13	12	0
3854	36	13	12	0
3855	38	13	12	0
3856	39	13	12	0
3857	40	13	12	0
3858	41	13	12	0
3859	42	13	12	0
3860	43	13	12	0
3861	44	13	12	0
3862	45	13	12	0
3863	46	13	12	0
3864	47	13	12	0
3865	48	13	12	0
3867	50	13	12	0
3868	51	13	12	0
3869	1	7	12	0
3870	2	7	12	0
3871	3	7	12	0
3872	4	7	12	0
3873	5	7	12	0
3874	6	7	12	0
3875	7	7	12	0
3876	8	7	12	0
3877	9	7	12	0
3878	10	7	12	0
3840	22	13	12	100
3879	11	7	12	0
3880	12	7	12	0
3881	13	7	12	0
3882	14	7	12	0
3883	15	7	12	0
3884	16	7	12	0
3885	17	7	12	0
3886	18	7	12	0
3888	20	7	12	0
3889	21	7	12	0
3891	23	7	12	0
3892	24	7	12	0
3893	25	7	12	0
3894	26	7	12	0
3895	27	7	12	0
3896	28	7	12	0
3897	29	7	12	0
3898	30	7	12	0
3899	31	7	12	0
3900	32	7	12	0
3901	33	7	12	0
3902	34	7	12	0
3903	35	7	12	0
3904	36	7	12	0
3905	38	7	12	0
3906	39	7	12	0
3907	40	7	12	0
3908	41	7	12	0
3909	42	7	12	0
3910	43	7	12	0
3911	44	7	12	0
3912	45	7	12	0
3913	46	7	12	0
3914	47	7	12	0
3915	48	7	12	0
3917	50	7	12	0
3918	51	7	12	0
3919	1	11	12	0
3920	2	11	12	0
3921	3	11	12	0
3922	4	11	12	0
3923	5	11	12	0
3924	6	11	12	0
3925	7	11	12	0
3926	8	11	12	0
3927	9	11	12	0
3928	10	11	12	0
3929	11	11	12	0
3930	12	11	12	0
3931	13	11	12	0
3932	14	11	12	0
3933	15	11	12	0
3934	16	11	12	0
3935	17	11	12	0
3936	18	11	12	0
3938	20	11	12	0
3939	21	11	12	0
3941	23	11	12	0
3942	24	11	12	0
3943	25	11	12	0
3944	26	11	12	0
3945	27	11	12	0
3946	28	11	12	0
3947	29	11	12	0
3948	30	11	12	0
3949	31	11	12	0
3950	32	11	12	0
3951	33	11	12	0
3952	34	11	12	0
3953	35	11	12	0
3954	36	11	12	0
3955	38	11	12	0
3956	39	11	12	0
3957	40	11	12	0
3958	41	11	12	0
3959	42	11	12	0
3961	44	11	12	0
3962	45	11	12	0
3963	46	11	12	0
3964	47	11	12	0
3965	48	11	12	0
3967	50	11	12	0
3968	51	11	12	0
3969	1	12	12	0
3970	2	12	12	0
3971	3	12	12	0
3972	4	12	12	0
3973	5	12	12	0
3974	6	12	12	0
3975	7	12	12	0
3976	8	12	12	0
3977	9	12	12	0
3978	10	12	12	0
3979	11	12	12	0
3980	12	12	12	0
3981	13	12	12	0
3982	14	12	12	0
3983	15	12	12	0
3984	16	12	12	0
3985	17	12	12	0
3986	18	12	12	0
3988	20	12	12	0
3989	21	12	12	0
3991	23	12	12	0
3992	24	12	12	0
3993	25	12	12	0
3994	26	12	12	0
3995	27	12	12	0
3996	28	12	12	0
3997	29	12	12	0
3998	30	12	12	0
3999	31	12	12	0
4000	32	12	12	0
4001	33	12	12	0
4002	34	12	12	0
4003	35	12	12	0
4004	36	12	12	0
4005	38	12	12	0
4006	39	12	12	0
4007	40	12	12	0
4008	41	12	12	0
4009	42	12	12	0
4010	43	12	12	0
4011	44	12	12	0
4012	45	12	12	0
4013	46	12	12	0
4014	47	12	12	0
4015	48	12	12	0
4017	50	12	12	0
4018	51	12	12	0
4019	1	8	12	0
4020	2	8	12	0
4021	3	8	12	0
4022	4	8	12	0
4023	5	8	12	0
4024	6	8	12	0
4025	7	8	12	0
4026	8	8	12	0
4027	9	8	12	0
4028	10	8	12	0
4029	11	8	12	0
4030	12	8	12	0
4031	13	8	12	0
4032	14	8	12	0
4033	15	8	12	0
4034	16	8	12	0
4035	17	8	12	0
4036	18	8	12	0
4038	20	8	12	0
4039	21	8	12	0
3887	19	7	12	21
3937	19	11	12	21
3987	19	12	12	20
4041	23	8	12	0
4042	24	8	12	0
4043	25	8	12	0
4044	26	8	12	0
4045	27	8	12	0
4046	28	8	12	0
4047	29	8	12	0
4048	30	8	12	0
4049	31	8	12	0
4050	32	8	12	0
4051	33	8	12	0
4052	34	8	12	0
4053	35	8	12	0
4054	36	8	12	0
4055	38	8	12	0
4056	39	8	12	0
4057	40	8	12	0
4058	41	8	12	0
4059	42	8	12	0
4060	43	8	12	0
4061	44	8	12	0
4062	45	8	12	0
4063	46	8	12	0
4064	47	8	12	0
4065	48	8	12	0
4067	50	8	12	0
4068	51	8	12	0
4069	1	10	12	0
4070	2	10	12	0
4071	3	10	12	0
4072	4	10	12	0
4073	5	10	12	0
4074	6	10	12	0
4075	7	10	12	0
4076	8	10	12	0
4077	9	10	12	0
4078	10	10	12	0
4079	11	10	12	0
4080	12	10	12	0
4081	13	10	12	0
4082	14	10	12	0
4083	15	10	12	0
4084	16	10	12	0
4085	17	10	12	0
4086	18	10	12	0
4088	20	10	12	0
4089	21	10	12	0
4091	23	10	12	0
4092	24	10	12	0
4093	25	10	12	0
4094	26	10	12	0
4095	27	10	12	0
4096	28	10	12	0
4097	29	10	12	0
4098	30	10	12	0
4099	31	10	12	0
4100	32	10	12	0
4101	33	10	12	0
4102	34	10	12	0
4103	35	10	12	0
4104	36	10	12	0
4105	38	10	12	0
4106	39	10	12	0
4107	40	10	12	0
4108	41	10	12	0
4109	42	10	12	0
4110	43	10	12	0
4111	44	10	12	0
4112	45	10	12	0
4113	46	10	12	0
4114	47	10	12	0
4115	48	10	12	0
4117	50	10	12	0
4118	51	10	12	0
4119	1	9	12	0
4120	2	9	12	0
4122	4	9	12	0
4123	5	9	12	0
4124	6	9	12	0
4125	7	9	12	0
4126	8	9	12	0
4127	9	9	12	0
4128	10	9	12	0
4129	11	9	12	0
4130	12	9	12	0
4131	13	9	12	0
4132	14	9	12	0
4133	15	9	12	0
4134	16	9	12	0
4135	17	9	12	0
4136	18	9	12	0
4138	20	9	12	0
4139	21	9	12	0
4141	23	9	12	0
4142	24	9	12	0
4143	25	9	12	0
4144	26	9	12	0
4145	27	9	12	0
4146	28	9	12	0
4147	29	9	12	0
4148	30	9	12	0
4149	31	9	12	0
4150	32	9	12	0
4151	33	9	12	0
4152	34	9	12	0
4153	35	9	12	0
4154	36	9	12	0
4155	38	9	12	0
4156	39	9	12	0
4157	40	9	12	0
4158	41	9	12	0
4159	42	9	12	0
4160	43	9	12	0
4161	44	9	12	0
4162	45	9	12	0
4163	46	9	12	0
4164	47	9	12	0
4165	48	9	12	0
4167	50	9	12	0
4168	51	9	12	0
4169	1	14	12	0
4170	2	14	12	0
4171	3	14	12	0
4172	4	14	12	0
4173	5	14	12	0
4174	6	14	12	0
4175	7	14	12	0
4176	8	14	12	0
4177	9	14	12	0
4178	10	14	12	0
4179	11	14	12	0
4180	12	14	12	0
4181	13	14	12	0
4182	14	14	12	0
4183	15	14	12	0
4184	16	14	12	0
4185	17	14	12	0
4186	18	14	12	0
4188	20	14	12	0
4189	21	14	12	0
4191	23	14	12	0
4192	24	14	12	0
4193	25	14	12	0
4194	26	14	12	0
4195	27	14	12	0
4196	28	14	12	0
4197	29	14	12	0
4198	30	14	12	0
4199	31	14	12	0
4200	32	14	12	0
4201	33	14	12	0
4137	19	9	12	21
4087	19	10	12	21
4202	34	14	12	0
4203	35	14	12	0
4204	36	14	12	0
4205	38	14	12	0
4206	39	14	12	0
4207	40	14	12	0
4208	41	14	12	0
4209	42	14	12	0
4210	43	14	12	0
4211	44	14	12	0
4212	45	14	12	0
4213	46	14	12	0
4214	47	14	12	0
4215	48	14	12	0
4217	50	14	12	0
4218	51	14	12	0
4219	1	13	14	0
4220	2	13	14	0
4221	3	13	14	0
4222	4	13	14	0
4223	5	13	14	0
4224	6	13	14	0
4225	7	13	14	0
4226	8	13	14	0
4227	9	13	14	0
4228	10	13	14	0
4229	11	13	14	0
4230	12	13	14	0
4231	13	13	14	0
4232	14	13	14	0
4233	15	13	14	0
4234	16	13	14	0
4235	17	13	14	0
4236	18	13	14	0
4238	20	13	14	0
4239	21	13	14	0
4241	23	13	14	0
4242	24	13	14	0
4243	25	13	14	0
4245	27	13	14	0
4246	28	13	14	0
4247	29	13	14	0
4248	30	13	14	0
4249	31	13	14	0
4250	32	13	14	0
4251	33	13	14	0
4252	34	13	14	0
4253	35	13	14	0
4254	36	13	14	0
4255	38	13	14	0
4256	39	13	14	0
4257	40	13	14	0
4258	41	13	14	0
4259	42	13	14	0
4260	43	13	14	0
4261	44	13	14	0
4262	45	13	14	0
4263	46	13	14	0
4264	47	13	14	0
4265	48	13	14	0
4267	50	13	14	0
4268	51	13	14	0
4269	1	7	14	0
4270	2	7	14	0
4271	3	7	14	0
4272	4	7	14	0
4273	5	7	14	0
4274	6	7	14	0
4275	7	7	14	0
4276	8	7	14	0
4277	9	7	14	0
4278	10	7	14	0
4279	11	7	14	0
4280	12	7	14	0
4282	14	7	14	0
4283	15	7	14	0
4284	16	7	14	0
4285	17	7	14	0
4286	18	7	14	0
4288	20	7	14	0
4289	21	7	14	0
4291	23	7	14	0
4292	24	7	14	0
4293	25	7	14	0
4294	26	7	14	0
4295	27	7	14	0
4296	28	7	14	0
4297	29	7	14	0
4298	30	7	14	0
4299	31	7	14	0
4300	32	7	14	0
4301	33	7	14	0
4302	34	7	14	0
4303	35	7	14	0
4304	36	7	14	0
4305	38	7	14	0
4306	39	7	14	0
4307	40	7	14	0
4308	41	7	14	0
4309	42	7	14	0
4310	43	7	14	0
4311	44	7	14	0
4312	45	7	14	0
4313	46	7	14	0
4314	47	7	14	0
4315	48	7	14	0
4317	50	7	14	0
4318	51	7	14	0
4319	1	11	14	0
4320	2	11	14	0
4321	3	11	14	0
4322	4	11	14	0
4323	5	11	14	0
4324	6	11	14	0
4325	7	11	14	0
4326	8	11	14	0
4327	9	11	14	0
4328	10	11	14	0
4329	11	11	14	0
4330	12	11	14	0
4331	13	11	14	0
4332	14	11	14	0
4333	15	11	14	0
4334	16	11	14	0
4335	17	11	14	0
4336	18	11	14	0
4338	20	11	14	0
4339	21	11	14	0
4341	23	11	14	0
4342	24	11	14	0
4343	25	11	14	0
4344	26	11	14	0
4345	27	11	14	0
4346	28	11	14	0
4347	29	11	14	0
4348	30	11	14	0
4349	31	11	14	0
4350	32	11	14	0
4351	33	11	14	0
4352	34	11	14	0
4353	35	11	14	0
4354	36	11	14	0
4355	38	11	14	0
4356	39	11	14	0
4357	40	11	14	0
4358	41	11	14	0
4359	42	11	14	0
4360	43	11	14	0
4361	44	11	14	0
4362	45	11	14	0
4363	46	11	14	0
4240	22	13	14	100
4287	19	7	14	20
4337	19	11	14	21
4364	47	11	14	0
4365	48	11	14	0
4367	50	11	14	0
4368	51	11	14	0
4369	1	12	14	0
4370	2	12	14	0
4371	3	12	14	0
4372	4	12	14	0
4373	5	12	14	0
4374	6	12	14	0
4375	7	12	14	0
4376	8	12	14	0
4377	9	12	14	0
4378	10	12	14	0
4379	11	12	14	0
4380	12	12	14	0
4381	13	12	14	0
4382	14	12	14	0
4383	15	12	14	0
4384	16	12	14	0
4385	17	12	14	0
4386	18	12	14	0
4388	20	12	14	0
4389	21	12	14	0
4391	23	12	14	0
4392	24	12	14	0
4393	25	12	14	0
4394	26	12	14	0
4395	27	12	14	0
4396	28	12	14	0
4397	29	12	14	0
4398	30	12	14	0
4399	31	12	14	0
4400	32	12	14	0
4401	33	12	14	0
4402	34	12	14	0
4403	35	12	14	0
4404	36	12	14	0
4405	38	12	14	0
4406	39	12	14	0
4407	40	12	14	0
4408	41	12	14	0
4409	42	12	14	0
4410	43	12	14	0
4411	44	12	14	0
4412	45	12	14	0
4413	46	12	14	0
4414	47	12	14	0
4415	48	12	14	0
4417	50	12	14	0
4418	51	12	14	0
4419	1	8	14	0
4420	2	8	14	0
4421	3	8	14	0
4422	4	8	14	0
4423	5	8	14	0
4424	6	8	14	0
4425	7	8	14	0
4426	8	8	14	0
4427	9	8	14	0
4428	10	8	14	0
4429	11	8	14	0
4430	12	8	14	0
4431	13	8	14	0
4432	14	8	14	0
4433	15	8	14	0
4434	16	8	14	0
4435	17	8	14	0
4436	18	8	14	0
4438	20	8	14	0
4439	21	8	14	0
4441	23	8	14	0
4442	24	8	14	0
4443	25	8	14	0
4444	26	8	14	0
4445	27	8	14	0
4446	28	8	14	0
4447	29	8	14	0
4448	30	8	14	0
4449	31	8	14	0
4450	32	8	14	0
4451	33	8	14	0
4452	34	8	14	0
4453	35	8	14	0
4454	36	8	14	0
4455	38	8	14	0
4456	39	8	14	0
4457	40	8	14	0
4458	41	8	14	0
4459	42	8	14	0
4460	43	8	14	0
4461	44	8	14	0
4462	45	8	14	0
4463	46	8	14	0
4464	47	8	14	0
4465	48	8	14	0
4467	50	8	14	0
4468	51	8	14	0
4469	1	10	14	0
4470	2	10	14	0
4471	3	10	14	0
4472	4	10	14	0
4473	5	10	14	0
4474	6	10	14	0
4475	7	10	14	0
4476	8	10	14	0
4477	9	10	14	0
4478	10	10	14	0
4479	11	10	14	0
4480	12	10	14	0
4481	13	10	14	0
4482	14	10	14	0
4483	15	10	14	0
4484	16	10	14	0
4485	17	10	14	0
4486	18	10	14	0
4488	20	10	14	0
4489	21	10	14	0
4491	23	10	14	0
4492	24	10	14	0
4493	25	10	14	0
4494	26	10	14	0
4495	27	10	14	0
4496	28	10	14	0
4497	29	10	14	0
4498	30	10	14	0
4499	31	10	14	0
4500	32	10	14	0
4501	33	10	14	0
4502	34	10	14	0
4503	35	10	14	0
4504	36	10	14	0
4505	38	10	14	0
4506	39	10	14	0
4507	40	10	14	0
4508	41	10	14	0
4509	42	10	14	0
4510	43	10	14	0
4511	44	10	14	0
4512	45	10	14	0
4513	46	10	14	0
4514	47	10	14	0
4515	48	10	14	0
4517	50	10	14	0
4518	51	10	14	0
4519	1	9	14	0
4520	2	9	14	0
4521	3	9	14	0
4522	4	9	14	0
4523	5	9	14	0
4524	6	9	14	0
4525	7	9	14	0
4387	19	12	14	20
4487	19	10	14	21
4526	8	9	14	0
4527	9	9	14	0
4528	10	9	14	0
4529	11	9	14	0
4530	12	9	14	0
4531	13	9	14	0
4532	14	9	14	0
4533	15	9	14	0
4534	16	9	14	0
4535	17	9	14	0
4536	18	9	14	0
4538	20	9	14	0
4539	21	9	14	0
4541	23	9	14	0
4542	24	9	14	0
4543	25	9	14	0
4544	26	9	14	0
4545	27	9	14	0
4546	28	9	14	0
4547	29	9	14	0
4548	30	9	14	0
4549	31	9	14	0
4550	32	9	14	0
4551	33	9	14	0
4552	34	9	14	0
4553	35	9	14	0
4554	36	9	14	0
4555	38	9	14	0
4556	39	9	14	0
4557	40	9	14	0
4558	41	9	14	0
4559	42	9	14	0
4560	43	9	14	0
4561	44	9	14	0
4562	45	9	14	0
4563	46	9	14	0
4564	47	9	14	0
4565	48	9	14	0
4567	50	9	14	0
4568	51	9	14	0
4569	1	14	14	0
4570	2	14	14	0
4571	3	14	14	0
4572	4	14	14	0
4573	5	14	14	0
4574	6	14	14	0
4575	7	14	14	0
4576	8	14	14	0
4577	9	14	14	0
4578	10	14	14	0
4579	11	14	14	0
4580	12	14	14	0
4581	13	14	14	0
4582	14	14	14	0
4583	15	14	14	0
4584	16	14	14	0
4585	17	14	14	0
4586	18	14	14	0
4588	20	14	14	0
4589	21	14	14	0
4591	23	14	14	0
4592	24	14	14	0
4593	25	14	14	0
4594	26	14	14	0
4595	27	14	14	0
4596	28	14	14	0
4597	29	14	14	0
4598	30	14	14	0
4599	31	14	14	0
4600	32	14	14	0
4602	34	14	14	0
4603	35	14	14	0
4604	36	14	14	0
4605	38	14	14	0
4606	39	14	14	0
4607	40	14	14	0
4608	41	14	14	0
4609	42	14	14	0
4610	43	14	14	0
4611	44	14	14	0
4612	45	14	14	0
4613	46	14	14	0
4614	47	14	14	0
4615	48	14	14	0
4617	50	14	14	0
4618	51	14	14	0
4619	1	13	16	0
4620	2	13	16	0
4621	3	13	16	0
4622	4	13	16	0
4623	5	13	16	0
4624	6	13	16	0
4625	7	13	16	0
4626	8	13	16	0
4627	9	13	16	0
4628	10	13	16	0
4629	11	13	16	0
4630	12	13	16	0
4631	13	13	16	0
4632	14	13	16	0
4633	15	13	16	0
4634	16	13	16	0
4635	17	13	16	0
4636	18	13	16	0
4638	20	13	16	0
4639	21	13	16	0
4641	23	13	16	0
4642	24	13	16	0
4643	25	13	16	0
4645	27	13	16	0
4646	28	13	16	0
4647	29	13	16	0
4648	30	13	16	0
4649	31	13	16	0
4650	32	13	16	0
4651	33	13	16	0
4652	34	13	16	0
4653	35	13	16	0
4654	36	13	16	0
4655	38	13	16	0
4656	39	13	16	0
4657	40	13	16	0
4658	41	13	16	0
4659	42	13	16	0
4660	43	13	16	0
4661	44	13	16	0
4662	45	13	16	0
4663	46	13	16	0
4664	47	13	16	0
4665	48	13	16	0
4667	50	13	16	0
4668	51	13	16	0
4669	1	7	16	0
4670	2	7	16	0
4671	3	7	16	0
4672	4	7	16	0
4673	5	7	16	0
4674	6	7	16	0
4675	7	7	16	0
4676	8	7	16	0
4677	9	7	16	0
4678	10	7	16	0
4679	11	7	16	0
4680	12	7	16	0
4681	13	7	16	0
4682	14	7	16	0
4683	15	7	16	0
4684	16	7	16	0
4685	17	7	16	0
4686	18	7	16	0
4640	22	13	16	100
4687	19	7	16	22
4537	19	9	14	21
4688	20	7	16	0
4689	21	7	16	0
4691	23	7	16	0
4692	24	7	16	0
4693	25	7	16	0
4694	26	7	16	0
4695	27	7	16	0
4696	28	7	16	0
4697	29	7	16	0
4698	30	7	16	0
4699	31	7	16	0
4700	32	7	16	0
4701	33	7	16	0
4702	34	7	16	0
4703	35	7	16	0
4704	36	7	16	0
4705	38	7	16	0
4706	39	7	16	0
4707	40	7	16	0
4708	41	7	16	0
4709	42	7	16	0
4710	43	7	16	0
4711	44	7	16	0
4712	45	7	16	0
4713	46	7	16	0
4714	47	7	16	0
4715	48	7	16	0
4717	50	7	16	0
4718	51	7	16	0
4719	1	11	16	0
4720	2	11	16	0
4721	3	11	16	0
4722	4	11	16	0
4723	5	11	16	0
4724	6	11	16	0
4725	7	11	16	0
4726	8	11	16	0
4727	9	11	16	0
4728	10	11	16	0
4729	11	11	16	0
4730	12	11	16	0
4731	13	11	16	0
4732	14	11	16	0
4733	15	11	16	0
4734	16	11	16	0
4735	17	11	16	0
4736	18	11	16	0
4738	20	11	16	0
4739	21	11	16	0
4741	23	11	16	0
4742	24	11	16	0
4743	25	11	16	0
4744	26	11	16	0
4745	27	11	16	0
4746	28	11	16	0
4747	29	11	16	0
4748	30	11	16	0
4749	31	11	16	0
4750	32	11	16	0
4751	33	11	16	0
4752	34	11	16	0
4753	35	11	16	0
4754	36	11	16	0
4755	38	11	16	0
4756	39	11	16	0
4757	40	11	16	0
4758	41	11	16	0
4759	42	11	16	0
4760	43	11	16	0
4762	45	11	16	0
4763	46	11	16	0
4764	47	11	16	0
4765	48	11	16	0
4767	50	11	16	0
4768	51	11	16	0
4769	1	12	16	0
4770	2	12	16	0
4771	3	12	16	0
4772	4	12	16	0
4773	5	12	16	0
4774	6	12	16	0
4775	7	12	16	0
4776	8	12	16	0
4777	9	12	16	0
4778	10	12	16	0
4779	11	12	16	0
4780	12	12	16	0
4781	13	12	16	0
4782	14	12	16	0
4783	15	12	16	0
4784	16	12	16	0
4785	17	12	16	0
4786	18	12	16	0
4788	20	12	16	0
4789	21	12	16	0
4791	23	12	16	0
4792	24	12	16	0
4793	25	12	16	0
4794	26	12	16	0
4795	27	12	16	0
4796	28	12	16	0
4797	29	12	16	0
4798	30	12	16	0
4799	31	12	16	0
4800	32	12	16	0
4801	33	12	16	0
4802	34	12	16	0
4803	35	12	16	0
4804	36	12	16	0
4805	38	12	16	0
4806	39	12	16	0
4807	40	12	16	0
4808	41	12	16	0
4809	42	12	16	0
4810	43	12	16	0
4811	44	12	16	0
4812	45	12	16	0
4813	46	12	16	0
4814	47	12	16	0
4815	48	12	16	0
4817	50	12	16	0
4818	51	12	16	0
4819	1	8	16	0
4820	2	8	16	0
4821	3	8	16	0
4822	4	8	16	0
4823	5	8	16	0
4824	6	8	16	0
4825	7	8	16	0
4826	8	8	16	0
4827	9	8	16	0
4828	10	8	16	0
4829	11	8	16	0
4830	12	8	16	0
4831	13	8	16	0
4832	14	8	16	0
4833	15	8	16	0
4834	16	8	16	0
4835	17	8	16	0
4836	18	8	16	0
4838	20	8	16	0
4839	21	8	16	0
4841	23	8	16	0
4842	24	8	16	0
4843	25	8	16	0
4844	26	8	16	0
4845	27	8	16	0
4846	28	8	16	0
4847	29	8	16	0
4848	30	8	16	0
4849	31	8	16	0
4737	19	11	16	21
4787	19	12	16	20
4850	32	8	16	0
4851	33	8	16	0
4852	34	8	16	0
4853	35	8	16	0
4854	36	8	16	0
4855	38	8	16	0
4856	39	8	16	0
4857	40	8	16	0
4858	41	8	16	0
4859	42	8	16	0
4860	43	8	16	0
4861	44	8	16	0
4862	45	8	16	0
4863	46	8	16	0
4864	47	8	16	0
4865	48	8	16	0
4867	50	8	16	0
4868	51	8	16	0
4869	1	10	16	0
4870	2	10	16	0
4871	3	10	16	0
4872	4	10	16	0
4873	5	10	16	0
4874	6	10	16	0
4875	7	10	16	0
4876	8	10	16	0
4877	9	10	16	0
4878	10	10	16	0
4879	11	10	16	0
4880	12	10	16	0
4881	13	10	16	0
4882	14	10	16	0
4883	15	10	16	0
4884	16	10	16	0
4885	17	10	16	0
4886	18	10	16	0
4888	20	10	16	0
4889	21	10	16	0
4891	23	10	16	0
4892	24	10	16	0
4893	25	10	16	0
4894	26	10	16	0
4895	27	10	16	0
4896	28	10	16	0
4897	29	10	16	0
4898	30	10	16	0
4899	31	10	16	0
4900	32	10	16	0
4901	33	10	16	0
4902	34	10	16	0
4903	35	10	16	0
4904	36	10	16	0
4905	38	10	16	0
4906	39	10	16	0
4907	40	10	16	0
4908	41	10	16	0
4909	42	10	16	0
4910	43	10	16	0
4911	44	10	16	0
4912	45	10	16	0
4913	46	10	16	0
4914	47	10	16	0
4915	48	10	16	0
4917	50	10	16	0
4918	51	10	16	0
4919	1	9	16	0
4920	2	9	16	0
4921	3	9	16	0
4923	5	9	16	0
4924	6	9	16	0
4925	7	9	16	0
4926	8	9	16	0
4927	9	9	16	0
4928	10	9	16	0
4929	11	9	16	0
4930	12	9	16	0
4931	13	9	16	0
4932	14	9	16	0
4933	15	9	16	0
4934	16	9	16	0
4935	17	9	16	0
4936	18	9	16	0
4938	20	9	16	0
4939	21	9	16	0
4941	23	9	16	0
4942	24	9	16	0
4943	25	9	16	0
4944	26	9	16	0
4945	27	9	16	0
4946	28	9	16	0
4947	29	9	16	0
4948	30	9	16	0
4949	31	9	16	0
4950	32	9	16	0
4951	33	9	16	0
4952	34	9	16	0
4953	35	9	16	0
4954	36	9	16	0
4955	38	9	16	0
4956	39	9	16	0
4957	40	9	16	0
4958	41	9	16	0
4959	42	9	16	0
4960	43	9	16	0
4961	44	9	16	0
4962	45	9	16	0
4963	46	9	16	0
4964	47	9	16	0
4965	48	9	16	0
4967	50	9	16	0
4968	51	9	16	0
4969	1	14	16	0
4970	2	14	16	0
4971	3	14	16	0
4972	4	14	16	0
4973	5	14	16	0
4974	6	14	16	0
4975	7	14	16	0
4976	8	14	16	0
4977	9	14	16	0
4978	10	14	16	0
4979	11	14	16	0
4980	12	14	16	0
4981	13	14	16	0
4982	14	14	16	0
4983	15	14	16	0
4984	16	14	16	0
4985	17	14	16	0
4986	18	14	16	0
4988	20	14	16	0
4989	21	14	16	0
4991	23	14	16	0
4992	24	14	16	0
4993	25	14	16	0
4994	26	14	16	0
4995	27	14	16	0
4996	28	14	16	0
4997	29	14	16	0
4998	30	14	16	0
4999	31	14	16	0
5000	32	14	16	0
5001	33	14	16	0
5002	34	14	16	0
5003	35	14	16	0
5004	36	14	16	0
5005	38	14	16	0
5006	39	14	16	0
5007	40	14	16	0
5008	41	14	16	0
5009	42	14	16	0
5010	43	14	16	0
4937	19	9	16	21
4887	19	10	16	21
5011	44	14	16	0
5012	45	14	16	0
5013	46	14	16	0
5014	47	14	16	0
5015	48	14	16	0
5017	50	14	16	0
5018	51	14	16	0
5019	1	13	PP	0
5020	2	13	PP	0
5021	3	13	PP	0
5022	4	13	PP	0
5023	5	13	PP	0
5024	6	13	PP	0
5025	7	13	PP	0
5026	8	13	PP	0
5027	9	13	PP	0
5028	10	13	PP	0
5029	11	13	PP	0
5030	12	13	PP	0
5031	13	13	PP	0
5032	14	13	PP	0
5033	15	13	PP	0
5034	16	13	PP	0
5035	17	13	PP	0
5036	18	13	PP	0
5038	20	13	PP	0
5039	21	13	PP	0
5041	23	13	PP	0
5042	24	13	PP	0
5043	25	13	PP	0
5045	27	13	PP	0
5046	28	13	PP	0
5047	29	13	PP	0
5048	30	13	PP	0
5049	31	13	PP	0
5050	32	13	PP	0
5051	33	13	PP	0
5052	34	13	PP	0
5053	35	13	PP	0
5054	36	13	PP	0
5055	38	13	PP	0
5056	39	13	PP	0
5057	40	13	PP	0
5058	41	13	PP	0
5059	42	13	PP	0
5060	43	13	PP	0
5061	44	13	PP	0
5062	45	13	PP	0
5063	46	13	PP	0
5064	47	13	PP	0
5065	48	13	PP	0
5067	50	13	PP	0
5068	51	13	PP	0
5069	1	7	PP	0
5070	2	7	PP	0
5071	3	7	PP	0
5072	4	7	PP	0
5073	5	7	PP	0
5074	6	7	PP	0
5075	7	7	PP	0
5076	8	7	PP	0
5077	9	7	PP	0
5078	10	7	PP	0
5079	11	7	PP	0
5080	12	7	PP	0
5081	13	7	PP	0
5083	15	7	PP	0
5084	16	7	PP	0
5085	17	7	PP	0
5086	18	7	PP	0
5088	20	7	PP	0
5089	21	7	PP	0
5091	23	7	PP	0
5092	24	7	PP	0
5093	25	7	PP	0
5094	26	7	PP	0
5095	27	7	PP	0
5096	28	7	PP	0
5097	29	7	PP	0
5098	30	7	PP	0
5099	31	7	PP	0
5100	32	7	PP	0
5101	33	7	PP	0
5102	34	7	PP	0
5103	35	7	PP	0
5104	36	7	PP	0
5105	38	7	PP	0
5106	39	7	PP	0
5107	40	7	PP	0
5108	41	7	PP	0
5109	42	7	PP	0
5110	43	7	PP	0
5111	44	7	PP	0
5112	45	7	PP	0
5113	46	7	PP	0
5114	47	7	PP	0
5115	48	7	PP	0
5117	50	7	PP	0
5118	51	7	PP	0
5119	1	11	PP	0
5120	2	11	PP	0
5121	3	11	PP	0
5122	4	11	PP	0
5123	5	11	PP	0
5124	6	11	PP	0
5125	7	11	PP	0
5126	8	11	PP	0
5127	9	11	PP	0
5128	10	11	PP	0
5129	11	11	PP	0
5130	12	11	PP	0
5131	13	11	PP	0
5132	14	11	PP	0
5133	15	11	PP	0
5134	16	11	PP	0
5135	17	11	PP	0
5136	18	11	PP	0
5138	20	11	PP	0
5139	21	11	PP	0
5141	23	11	PP	0
5142	24	11	PP	0
5143	25	11	PP	0
5144	26	11	PP	0
5145	27	11	PP	0
5146	28	11	PP	0
5147	29	11	PP	0
5148	30	11	PP	0
5149	31	11	PP	0
5150	32	11	PP	0
5151	33	11	PP	0
5152	34	11	PP	0
5153	35	11	PP	0
5154	36	11	PP	0
5155	38	11	PP	0
5156	39	11	PP	0
5157	40	11	PP	0
5158	41	11	PP	0
5159	42	11	PP	0
5160	43	11	PP	0
5161	44	11	PP	0
5162	45	11	PP	0
5163	46	11	PP	0
5164	47	11	PP	0
5165	48	11	PP	0
5167	50	11	PP	0
5168	51	11	PP	0
5169	1	12	PP	0
5170	2	12	PP	0
5171	3	12	PP	0
5172	4	12	PP	0
5173	5	12	PP	0
5040	22	13	PP	100
5087	19	7	PP	22
5137	19	11	PP	21
5174	6	12	PP	0
5175	7	12	PP	0
5176	8	12	PP	0
5177	9	12	PP	0
5178	10	12	PP	0
5179	11	12	PP	0
5180	12	12	PP	0
5181	13	12	PP	0
5182	14	12	PP	0
5183	15	12	PP	0
5184	16	12	PP	0
5185	17	12	PP	0
5186	18	12	PP	0
5188	20	12	PP	0
5189	21	12	PP	0
5191	23	12	PP	0
5192	24	12	PP	0
5193	25	12	PP	0
5194	26	12	PP	0
5195	27	12	PP	0
5196	28	12	PP	0
5197	29	12	PP	0
5198	30	12	PP	0
5199	31	12	PP	0
5200	32	12	PP	0
5201	33	12	PP	0
5202	34	12	PP	0
5203	35	12	PP	0
5204	36	12	PP	0
5205	38	12	PP	0
5206	39	12	PP	0
5207	40	12	PP	0
5208	41	12	PP	0
5209	42	12	PP	0
5210	43	12	PP	0
5211	44	12	PP	0
5212	45	12	PP	0
5213	46	12	PP	0
5214	47	12	PP	0
5215	48	12	PP	0
5217	50	12	PP	0
5218	51	12	PP	0
5219	1	8	PP	0
5220	2	8	PP	0
5221	3	8	PP	0
5222	4	8	PP	0
5223	5	8	PP	0
5224	6	8	PP	0
5225	7	8	PP	0
5226	8	8	PP	0
5227	9	8	PP	0
5228	10	8	PP	0
5229	11	8	PP	0
5230	12	8	PP	0
5231	13	8	PP	0
5232	14	8	PP	0
5233	15	8	PP	0
5234	16	8	PP	0
5235	17	8	PP	0
5236	18	8	PP	0
5238	20	8	PP	0
5239	21	8	PP	0
5241	23	8	PP	0
5242	24	8	PP	0
5243	25	8	PP	0
5244	26	8	PP	0
5245	27	8	PP	0
5246	28	8	PP	0
5247	29	8	PP	0
5248	30	8	PP	0
5249	31	8	PP	0
5250	32	8	PP	0
5251	33	8	PP	0
5252	34	8	PP	0
5253	35	8	PP	0
5254	36	8	PP	0
5255	38	8	PP	0
5256	39	8	PP	0
5257	40	8	PP	0
5258	41	8	PP	0
5259	42	8	PP	0
5260	43	8	PP	0
5261	44	8	PP	0
5262	45	8	PP	0
5263	46	8	PP	0
5264	47	8	PP	0
5265	48	8	PP	0
5267	50	8	PP	0
5268	51	8	PP	0
5269	1	10	PP	0
5270	2	10	PP	0
5271	3	10	PP	0
5272	4	10	PP	0
5273	5	10	PP	0
5274	6	10	PP	0
5275	7	10	PP	0
5276	8	10	PP	0
5277	9	10	PP	0
5278	10	10	PP	0
5279	11	10	PP	0
5280	12	10	PP	0
5281	13	10	PP	0
5282	14	10	PP	0
5283	15	10	PP	0
5284	16	10	PP	0
5285	17	10	PP	0
5286	18	10	PP	0
5288	20	10	PP	0
5289	21	10	PP	0
5291	23	10	PP	0
5292	24	10	PP	0
5293	25	10	PP	0
5294	26	10	PP	0
5295	27	10	PP	0
5296	28	10	PP	0
5297	29	10	PP	0
5298	30	10	PP	0
5299	31	10	PP	0
5300	32	10	PP	0
5301	33	10	PP	0
5302	34	10	PP	0
5303	35	10	PP	0
5304	36	10	PP	0
5305	38	10	PP	0
5306	39	10	PP	0
5307	40	10	PP	0
5308	41	10	PP	0
5309	42	10	PP	0
5310	43	10	PP	0
5311	44	10	PP	0
5312	45	10	PP	0
5313	46	10	PP	0
5314	47	10	PP	0
5315	48	10	PP	0
5317	50	10	PP	0
5318	51	10	PP	0
5319	1	9	PP	0
5320	2	9	PP	0
5321	3	9	PP	0
5322	4	9	PP	0
5323	5	9	PP	0
5324	6	9	PP	0
5325	7	9	PP	0
5326	8	9	PP	0
5327	9	9	PP	0
5328	10	9	PP	0
5329	11	9	PP	0
5330	12	9	PP	0
5331	13	9	PP	0
5332	14	9	PP	0
5333	15	9	PP	0
5334	16	9	PP	0
5187	19	12	PP	20
5287	19	10	PP	21
5335	17	9	PP	0
5336	18	9	PP	0
5338	20	9	PP	0
5339	21	9	PP	0
5341	23	9	PP	0
5342	24	9	PP	0
5343	25	9	PP	0
5344	26	9	PP	0
5345	27	9	PP	0
5346	28	9	PP	0
5347	29	9	PP	0
5348	30	9	PP	0
5349	31	9	PP	0
5350	32	9	PP	0
5351	33	9	PP	0
5352	34	9	PP	0
5353	35	9	PP	0
5354	36	9	PP	0
5355	38	9	PP	0
5356	39	9	PP	0
5357	40	9	PP	0
5358	41	9	PP	0
5359	42	9	PP	0
5360	43	9	PP	0
5361	44	9	PP	0
5362	45	9	PP	0
5363	46	9	PP	0
5364	47	9	PP	0
5365	48	9	PP	0
5367	50	9	PP	0
5368	51	9	PP	0
5369	1	14	PP	0
5370	2	14	PP	0
5371	3	14	PP	0
5372	4	14	PP	0
5373	5	14	PP	0
5374	6	14	PP	0
5375	7	14	PP	0
5376	8	14	PP	0
5377	9	14	PP	0
5378	10	14	PP	0
5379	11	14	PP	0
5380	12	14	PP	0
5381	13	14	PP	0
5382	14	14	PP	0
5383	15	14	PP	0
5384	16	14	PP	0
5385	17	14	PP	0
5386	18	14	PP	0
5388	20	14	PP	0
5389	21	14	PP	0
5391	23	14	PP	0
5392	24	14	PP	0
5393	25	14	PP	0
5394	26	14	PP	0
5395	27	14	PP	0
5396	28	14	PP	0
5397	29	14	PP	0
5398	30	14	PP	0
5399	31	14	PP	0
5400	32	14	PP	0
5401	33	14	PP	0
5403	35	14	PP	0
5404	36	14	PP	0
5405	38	14	PP	0
5406	39	14	PP	0
5407	40	14	PP	0
5408	41	14	PP	0
5409	42	14	PP	0
5410	43	14	PP	0
5411	44	14	PP	0
5412	45	14	PP	0
5413	46	14	PP	0
5414	47	14	PP	0
5415	48	14	PP	0
5417	50	14	PP	0
5418	51	14	PP	0
5419	1	13	P	0
5420	2	13	P	0
5421	3	13	P	0
5422	4	13	P	0
5423	5	13	P	0
5424	6	13	P	0
5425	7	13	P	0
5426	8	13	P	0
5427	9	13	P	0
5428	10	13	P	0
5429	11	13	P	0
5430	12	13	P	0
5431	13	13	P	0
5432	14	13	P	0
5433	15	13	P	0
5434	16	13	P	0
5435	17	13	P	0
5436	18	13	P	0
5438	20	13	P	0
5439	21	13	P	0
5441	23	13	P	0
5442	24	13	P	0
5443	25	13	P	0
5445	27	13	P	0
5446	28	13	P	0
5447	29	13	P	0
5448	30	13	P	0
5449	31	13	P	0
5450	32	13	P	0
5451	33	13	P	0
5452	34	13	P	0
5453	35	13	P	0
5454	36	13	P	0
5455	38	13	P	0
5456	39	13	P	0
5457	40	13	P	0
5458	41	13	P	0
5459	42	13	P	0
5460	43	13	P	0
5461	44	13	P	0
5462	45	13	P	0
5463	46	13	P	0
5464	47	13	P	0
5465	48	13	P	0
5467	50	13	P	0
5468	51	13	P	0
5469	1	7	P	0
5470	2	7	P	0
5471	3	7	P	0
5472	4	7	P	0
5473	5	7	P	0
5474	6	7	P	0
5475	7	7	P	0
5476	8	7	P	0
5477	9	7	P	0
5478	10	7	P	0
5479	11	7	P	0
5480	12	7	P	0
5481	13	7	P	0
5482	14	7	P	0
5483	15	7	P	0
5484	16	7	P	0
5485	17	7	P	0
5486	18	7	P	0
5488	20	7	P	0
5489	21	7	P	0
5491	23	7	P	0
5492	24	7	P	0
5493	25	7	P	0
5494	26	7	P	0
5495	27	7	P	0
5496	28	7	P	0
5440	22	13	P	100
5487	19	7	P	22
5387	19	14	PP	22
5337	19	9	PP	21
5497	29	7	P	0
5498	30	7	P	0
5499	31	7	P	0
5500	32	7	P	0
5501	33	7	P	0
5502	34	7	P	0
5503	35	7	P	0
5504	36	7	P	0
5505	38	7	P	0
5506	39	7	P	0
5507	40	7	P	0
5508	41	7	P	0
5509	42	7	P	0
5510	43	7	P	0
5511	44	7	P	0
5512	45	7	P	0
5513	46	7	P	0
5514	47	7	P	0
5515	48	7	P	0
5517	50	7	P	0
5518	51	7	P	0
5519	1	11	P	0
5520	2	11	P	0
5521	3	11	P	0
5522	4	11	P	0
5523	5	11	P	0
5524	6	11	P	0
5525	7	11	P	0
5526	8	11	P	0
5527	9	11	P	0
5528	10	11	P	0
5529	11	11	P	0
5530	12	11	P	0
5531	13	11	P	0
5532	14	11	P	0
5533	15	11	P	0
5534	16	11	P	0
5535	17	11	P	0
5536	18	11	P	0
5538	20	11	P	0
5539	21	11	P	0
5541	23	11	P	0
5542	24	11	P	0
5543	25	11	P	0
5544	26	11	P	0
5545	27	11	P	0
5546	28	11	P	0
5547	29	11	P	0
5548	30	11	P	0
5549	31	11	P	0
5550	32	11	P	0
5551	33	11	P	0
5552	34	11	P	0
5553	35	11	P	0
5554	36	11	P	0
5555	38	11	P	0
5556	39	11	P	0
5557	40	11	P	0
5558	41	11	P	0
5559	42	11	P	0
5560	43	11	P	0
5561	44	11	P	0
5563	46	11	P	0
5564	47	11	P	0
5565	48	11	P	0
5567	50	11	P	0
5568	51	11	P	0
5569	1	12	P	0
5570	2	12	P	0
5571	3	12	P	0
5572	4	12	P	0
5573	5	12	P	0
5574	6	12	P	0
5575	7	12	P	0
5576	8	12	P	0
5577	9	12	P	0
5578	10	12	P	0
5579	11	12	P	0
5580	12	12	P	0
5581	13	12	P	0
5582	14	12	P	0
5583	15	12	P	0
5584	16	12	P	0
5585	17	12	P	0
5586	18	12	P	0
5588	20	12	P	0
5589	21	12	P	0
5591	23	12	P	0
5592	24	12	P	0
5593	25	12	P	0
5594	26	12	P	0
5595	27	12	P	0
5596	28	12	P	0
5597	29	12	P	0
5598	30	12	P	0
5599	31	12	P	0
5600	32	12	P	0
5601	33	12	P	0
5602	34	12	P	0
5603	35	12	P	0
5604	36	12	P	0
5605	38	12	P	0
5606	39	12	P	0
5607	40	12	P	0
5608	41	12	P	0
5609	42	12	P	0
5610	43	12	P	0
5611	44	12	P	0
5612	45	12	P	0
5613	46	12	P	0
5614	47	12	P	0
5615	48	12	P	0
5617	50	12	P	0
5618	51	12	P	0
5619	1	8	P	0
5620	2	8	P	0
5621	3	8	P	0
5622	4	8	P	0
5623	5	8	P	0
5624	6	8	P	0
5625	7	8	P	0
5626	8	8	P	0
5627	9	8	P	0
5628	10	8	P	0
5629	11	8	P	0
5630	12	8	P	0
5631	13	8	P	0
5632	14	8	P	0
5633	15	8	P	0
5634	16	8	P	0
5635	17	8	P	0
5636	18	8	P	0
5638	20	8	P	0
5639	21	8	P	0
5641	23	8	P	0
5642	24	8	P	0
5643	25	8	P	0
5644	26	8	P	0
5645	27	8	P	0
5646	28	8	P	0
5647	29	8	P	0
5648	30	8	P	0
5649	31	8	P	0
5650	32	8	P	0
5651	33	8	P	0
5652	34	8	P	0
5653	35	8	P	0
5654	36	8	P	0
5655	38	8	P	0
5656	39	8	P	0
5657	40	8	P	0
5658	41	8	P	0
5537	19	11	P	21
5587	19	12	P	21
5659	42	8	P	0
5660	43	8	P	0
5661	44	8	P	0
5662	45	8	P	0
5663	46	8	P	0
5664	47	8	P	0
5665	48	8	P	0
5667	50	8	P	0
5668	51	8	P	0
5669	1	10	P	0
5670	2	10	P	0
5671	3	10	P	0
5672	4	10	P	0
5673	5	10	P	0
5674	6	10	P	0
5675	7	10	P	0
5676	8	10	P	0
5677	9	10	P	0
5678	10	10	P	0
5679	11	10	P	0
5680	12	10	P	0
5681	13	10	P	0
5682	14	10	P	0
5683	15	10	P	0
5684	16	10	P	0
5685	17	10	P	0
5686	18	10	P	0
5688	20	10	P	0
5689	21	10	P	0
5691	23	10	P	0
5692	24	10	P	0
5693	25	10	P	0
5694	26	10	P	0
5695	27	10	P	0
5696	28	10	P	0
5697	29	10	P	0
5698	30	10	P	0
5699	31	10	P	0
5700	32	10	P	0
5701	33	10	P	0
5702	34	10	P	0
5703	35	10	P	0
5704	36	10	P	0
5705	38	10	P	0
5706	39	10	P	0
5707	40	10	P	0
5708	41	10	P	0
5709	42	10	P	0
5710	43	10	P	0
5711	44	10	P	0
5712	45	10	P	0
5713	46	10	P	0
5714	47	10	P	0
5715	48	10	P	0
5717	50	10	P	0
5718	51	10	P	0
5719	1	9	P	0
5720	2	9	P	0
5721	3	9	P	0
5722	4	9	P	0
5724	6	9	P	0
5725	7	9	P	0
5726	8	9	P	0
5727	9	9	P	0
5728	10	9	P	0
5729	11	9	P	0
5730	12	9	P	0
5731	13	9	P	0
5732	14	9	P	0
5733	15	9	P	0
5734	16	9	P	0
5735	17	9	P	0
5736	18	9	P	0
5738	20	9	P	0
5739	21	9	P	0
5741	23	9	P	0
5742	24	9	P	0
5743	25	9	P	0
5744	26	9	P	0
5745	27	9	P	0
5746	28	9	P	0
5747	29	9	P	0
5748	30	9	P	0
5749	31	9	P	0
5750	32	9	P	0
5751	33	9	P	0
5752	34	9	P	0
5753	35	9	P	0
5754	36	9	P	0
5755	38	9	P	0
5756	39	9	P	0
5757	40	9	P	0
5758	41	9	P	0
5759	42	9	P	0
5760	43	9	P	0
5761	44	9	P	0
5762	45	9	P	0
5763	46	9	P	0
5764	47	9	P	0
5765	48	9	P	0
5767	50	9	P	0
5768	51	9	P	0
5769	1	14	P	0
5770	2	14	P	0
5771	3	14	P	0
5772	4	14	P	0
5773	5	14	P	0
5774	6	14	P	0
5775	7	14	P	0
5776	8	14	P	0
5777	9	14	P	0
5778	10	14	P	0
5779	11	14	P	0
5780	12	14	P	0
5781	13	14	P	0
5782	14	14	P	0
5783	15	14	P	0
5784	16	14	P	0
5785	17	14	P	0
5786	18	14	P	0
5788	20	14	P	0
5789	21	14	P	0
5791	23	14	P	0
5792	24	14	P	0
5793	25	14	P	0
5794	26	14	P	0
5795	27	14	P	0
5796	28	14	P	0
5797	29	14	P	0
5798	30	14	P	0
5799	31	14	P	0
5800	32	14	P	0
5801	33	14	P	0
5802	34	14	P	0
5803	35	14	P	0
5804	36	14	P	0
5805	38	14	P	0
5806	39	14	P	0
5807	40	14	P	0
5808	41	14	P	0
5809	42	14	P	0
5810	43	14	P	0
5811	44	14	P	0
5812	45	14	P	0
5813	46	14	P	0
5814	47	14	P	0
5815	48	14	P	0
5817	50	14	P	0
5818	51	14	P	0
5819	1	13	M	0
5820	2	13	M	0
5737	19	9	P	21
5687	19	10	P	21
5821	3	13	M	0
5822	4	13	M	0
5823	5	13	M	0
5824	6	13	M	0
5825	7	13	M	0
5826	8	13	M	0
5827	9	13	M	0
5828	10	13	M	0
5829	11	13	M	0
5830	12	13	M	0
5831	13	13	M	0
5832	14	13	M	0
5833	15	13	M	0
5834	16	13	M	0
5835	17	13	M	0
5836	18	13	M	0
5838	20	13	M	0
5839	21	13	M	0
5841	23	13	M	0
5842	24	13	M	0
5843	25	13	M	0
5845	27	13	M	0
5846	28	13	M	0
5847	29	13	M	0
5848	30	13	M	0
5849	31	13	M	0
5850	32	13	M	0
5851	33	13	M	0
5852	34	13	M	0
5853	35	13	M	0
5854	36	13	M	0
5855	38	13	M	0
5856	39	13	M	0
5857	40	13	M	0
5858	41	13	M	0
5859	42	13	M	0
5860	43	13	M	0
5861	44	13	M	0
5862	45	13	M	0
5863	46	13	M	0
5864	47	13	M	0
5865	48	13	M	0
5867	50	13	M	0
5868	51	13	M	0
5869	1	7	M	0
5870	2	7	M	0
5871	3	7	M	0
5872	4	7	M	0
5873	5	7	M	0
5874	6	7	M	0
5875	7	7	M	0
5876	8	7	M	0
5877	9	7	M	0
5878	10	7	M	0
5879	11	7	M	0
5880	12	7	M	0
5881	13	7	M	0
5882	14	7	M	0
5884	16	7	M	0
5885	17	7	M	0
5886	18	7	M	0
5888	20	7	M	0
5889	21	7	M	0
5891	23	7	M	0
5892	24	7	M	0
5893	25	7	M	0
5894	26	7	M	0
5895	27	7	M	0
5896	28	7	M	0
5897	29	7	M	0
5898	30	7	M	0
5899	31	7	M	0
5900	32	7	M	0
5901	33	7	M	0
5902	34	7	M	0
5903	35	7	M	0
5904	36	7	M	0
5905	38	7	M	0
5906	39	7	M	0
5907	40	7	M	0
5908	41	7	M	0
5909	42	7	M	0
5910	43	7	M	0
5911	44	7	M	0
5912	45	7	M	0
5913	46	7	M	0
5914	47	7	M	0
5915	48	7	M	0
5917	50	7	M	0
5918	51	7	M	0
5919	1	11	M	0
5920	2	11	M	0
5921	3	11	M	0
5922	4	11	M	0
5923	5	11	M	0
5924	6	11	M	0
5925	7	11	M	0
5926	8	11	M	0
5927	9	11	M	0
5928	10	11	M	0
5929	11	11	M	0
5930	12	11	M	0
5931	13	11	M	0
5932	14	11	M	0
5933	15	11	M	0
5934	16	11	M	0
5935	17	11	M	0
5936	18	11	M	0
5938	20	11	M	0
5939	21	11	M	0
5941	23	11	M	0
5942	24	11	M	0
5943	25	11	M	0
5944	26	11	M	0
5945	27	11	M	0
5946	28	11	M	0
5947	29	11	M	0
5948	30	11	M	0
5949	31	11	M	0
5950	32	11	M	0
5951	33	11	M	0
5952	34	11	M	0
5953	35	11	M	0
5954	36	11	M	0
5955	38	11	M	0
5956	39	11	M	0
5957	40	11	M	0
5958	41	11	M	0
5959	42	11	M	0
5960	43	11	M	0
5961	44	11	M	0
5962	45	11	M	0
5963	46	11	M	0
5964	47	11	M	0
5965	48	11	M	0
5967	50	11	M	0
5968	51	11	M	0
5969	1	12	M	0
5970	2	12	M	0
5971	3	12	M	0
5972	4	12	M	0
5973	5	12	M	0
5974	6	12	M	0
5975	7	12	M	0
5976	8	12	M	0
5977	9	12	M	0
5978	10	12	M	0
5979	11	12	M	0
5980	12	12	M	0
5981	13	12	M	0
5982	14	12	M	0
5840	22	13	M	100
5887	19	7	M	22
5937	19	11	M	21
5983	15	12	M	0
5984	16	12	M	0
5985	17	12	M	0
5986	18	12	M	0
5988	20	12	M	0
5989	21	12	M	0
5991	23	12	M	0
5992	24	12	M	0
5993	25	12	M	0
5994	26	12	M	0
5995	27	12	M	0
5996	28	12	M	0
5997	29	12	M	0
5998	30	12	M	0
5999	31	12	M	0
6000	32	12	M	0
6001	33	12	M	0
6002	34	12	M	0
6003	35	12	M	0
6004	36	12	M	0
6005	38	12	M	0
6006	39	12	M	0
6007	40	12	M	0
6008	41	12	M	0
6009	42	12	M	0
6010	43	12	M	0
6011	44	12	M	0
6012	45	12	M	0
6013	46	12	M	0
6014	47	12	M	0
6015	48	12	M	0
6017	50	12	M	0
6018	51	12	M	0
6019	1	8	M	0
6020	2	8	M	0
6021	3	8	M	0
6022	4	8	M	0
6023	5	8	M	0
6024	6	8	M	0
6025	7	8	M	0
6026	8	8	M	0
6027	9	8	M	0
6028	10	8	M	0
6029	11	8	M	0
6030	12	8	M	0
6031	13	8	M	0
6032	14	8	M	0
6033	15	8	M	0
6034	16	8	M	0
6035	17	8	M	0
6036	18	8	M	0
6038	20	8	M	0
6039	21	8	M	0
6041	23	8	M	0
6042	24	8	M	0
6043	25	8	M	0
6044	26	8	M	0
6045	27	8	M	0
6046	28	8	M	0
6047	29	8	M	0
6048	30	8	M	0
6049	31	8	M	0
6050	32	8	M	0
6051	33	8	M	0
6052	34	8	M	0
6053	35	8	M	0
6054	36	8	M	0
6055	38	8	M	0
6056	39	8	M	0
6057	40	8	M	0
6058	41	8	M	0
6059	42	8	M	0
6060	43	8	M	0
6061	44	8	M	0
6062	45	8	M	0
6063	46	8	M	0
6064	47	8	M	0
6065	48	8	M	0
6067	50	8	M	0
6068	51	8	M	0
6069	1	10	M	0
6070	2	10	M	0
6071	3	10	M	0
6072	4	10	M	0
6073	5	10	M	0
6074	6	10	M	0
6075	7	10	M	0
6076	8	10	M	0
6077	9	10	M	0
6078	10	10	M	0
6079	11	10	M	0
6080	12	10	M	0
6081	13	10	M	0
6082	14	10	M	0
6083	15	10	M	0
6084	16	10	M	0
6085	17	10	M	0
6086	18	10	M	0
6088	20	10	M	0
6089	21	10	M	0
6091	23	10	M	0
6092	24	10	M	0
6093	25	10	M	0
6094	26	10	M	0
6095	27	10	M	0
6096	28	10	M	0
6097	29	10	M	0
6098	30	10	M	0
6099	31	10	M	0
6100	32	10	M	0
6101	33	10	M	0
6102	34	10	M	0
6103	35	10	M	0
6104	36	10	M	0
6105	38	10	M	0
6106	39	10	M	0
6107	40	10	M	0
6108	41	10	M	0
6109	42	10	M	0
6110	43	10	M	0
6111	44	10	M	0
6112	45	10	M	0
6113	46	10	M	0
6114	47	10	M	0
6115	48	10	M	0
6117	50	10	M	0
6118	51	10	M	0
6119	1	9	M	0
6120	2	9	M	0
6121	3	9	M	0
6122	4	9	M	0
6123	5	9	M	0
6124	6	9	M	0
6125	7	9	M	0
6126	8	9	M	0
6127	9	9	M	0
6128	10	9	M	0
6129	11	9	M	0
6130	12	9	M	0
6131	13	9	M	0
6132	14	9	M	0
6133	15	9	M	0
6134	16	9	M	0
6135	17	9	M	0
6136	18	9	M	0
6138	20	9	M	0
6139	21	9	M	0
6141	23	9	M	0
6142	24	9	M	0
6143	25	9	M	0
6137	19	9	M	21
5987	19	12	M	20
6087	19	10	M	21
6144	26	9	M	0
6145	27	9	M	0
6146	28	9	M	0
6147	29	9	M	0
6148	30	9	M	0
6149	31	9	M	0
6150	32	9	M	0
6151	33	9	M	0
6152	34	9	M	0
6153	35	9	M	0
6154	36	9	M	0
6155	38	9	M	0
6156	39	9	M	0
6157	40	9	M	0
6158	41	9	M	0
6159	42	9	M	0
6160	43	9	M	0
6161	44	9	M	0
6162	45	9	M	0
6163	46	9	M	0
6164	47	9	M	0
6165	48	9	M	0
6167	50	9	M	0
6168	51	9	M	0
6169	1	14	M	0
6170	2	14	M	0
6171	3	14	M	0
6172	4	14	M	0
6173	5	14	M	0
6174	6	14	M	0
6175	7	14	M	0
6176	8	14	M	0
6177	9	14	M	0
6178	10	14	M	0
6179	11	14	M	0
6180	12	14	M	0
6181	13	14	M	0
6182	14	14	M	0
6183	15	14	M	0
6184	16	14	M	0
6185	17	14	M	0
6186	18	14	M	0
6188	20	14	M	0
6189	21	14	M	0
6191	23	14	M	0
6192	24	14	M	0
6193	25	14	M	0
6194	26	14	M	0
6195	27	14	M	0
6196	28	14	M	0
6197	29	14	M	0
6198	30	14	M	0
6199	31	14	M	0
6200	32	14	M	0
6201	33	14	M	0
6202	34	14	M	0
6204	36	14	M	0
6205	38	14	M	0
6206	39	14	M	0
6207	40	14	M	0
6208	41	14	M	0
6209	42	14	M	0
6210	43	14	M	0
6211	44	14	M	0
6212	45	14	M	0
6213	46	14	M	0
6214	47	14	M	0
6215	48	14	M	0
6217	50	14	M	0
6218	51	14	M	0
6219	1	13	G	0
6220	2	13	G	0
6221	3	13	G	0
6222	4	13	G	0
6223	5	13	G	0
6224	6	13	G	0
6225	7	13	G	0
6226	8	13	G	0
6227	9	13	G	0
6228	10	13	G	0
6229	11	13	G	0
6230	12	13	G	0
6231	13	13	G	0
6232	14	13	G	0
6233	15	13	G	0
6234	16	13	G	0
6235	17	13	G	0
6236	18	13	G	0
6238	20	13	G	0
6239	21	13	G	0
6241	23	13	G	0
6242	24	13	G	0
6243	25	13	G	0
6245	27	13	G	0
6246	28	13	G	0
6247	29	13	G	0
6248	30	13	G	0
6249	31	13	G	0
6250	32	13	G	0
6251	33	13	G	0
6252	34	13	G	0
6253	35	13	G	0
6254	36	13	G	0
6255	38	13	G	0
6256	39	13	G	0
6257	40	13	G	0
6258	41	13	G	0
6259	42	13	G	0
6260	43	13	G	0
6261	44	13	G	0
6262	45	13	G	0
6263	46	13	G	0
6264	47	13	G	0
6265	48	13	G	0
6267	50	13	G	0
6268	51	13	G	0
6269	1	7	G	0
6270	2	7	G	0
6271	3	7	G	0
6272	4	7	G	0
6273	5	7	G	0
6274	6	7	G	0
6275	7	7	G	0
6276	8	7	G	0
6277	9	7	G	0
6278	10	7	G	0
6279	11	7	G	0
6280	12	7	G	0
6281	13	7	G	0
6282	14	7	G	0
6283	15	7	G	0
6284	16	7	G	0
6285	17	7	G	0
6286	18	7	G	0
6288	20	7	G	0
6289	21	7	G	0
6291	23	7	G	0
6292	24	7	G	0
6293	25	7	G	0
6294	26	7	G	0
6295	27	7	G	0
6296	28	7	G	0
6297	29	7	G	0
6298	30	7	G	0
6299	31	7	G	0
6300	32	7	G	0
6301	33	7	G	0
6302	34	7	G	0
6303	35	7	G	0
6304	36	7	G	0
6305	38	7	G	0
6240	22	13	G	100
6287	19	7	G	22
6187	19	14	M	22
6306	39	7	G	0
6307	40	7	G	0
6308	41	7	G	0
6309	42	7	G	0
6310	43	7	G	0
6311	44	7	G	0
6312	45	7	G	0
6313	46	7	G	0
6314	47	7	G	0
6315	48	7	G	0
6317	50	7	G	0
6318	51	7	G	0
6319	1	11	G	0
6320	2	11	G	0
6321	3	11	G	0
6322	4	11	G	0
6323	5	11	G	0
6324	6	11	G	0
6325	7	11	G	0
6326	8	11	G	0
6327	9	11	G	0
6328	10	11	G	0
6329	11	11	G	0
6330	12	11	G	0
6331	13	11	G	0
6332	14	11	G	0
6333	15	11	G	0
6334	16	11	G	0
6335	17	11	G	0
6336	18	11	G	0
6338	20	11	G	0
6339	21	11	G	0
6341	23	11	G	0
6342	24	11	G	0
6343	25	11	G	0
6344	26	11	G	0
6345	27	11	G	0
6346	28	11	G	0
6347	29	11	G	0
6348	30	11	G	0
6349	31	11	G	0
6350	32	11	G	0
6351	33	11	G	0
6352	34	11	G	0
6353	35	11	G	0
6354	36	11	G	0
6355	38	11	G	0
6356	39	11	G	0
6357	40	11	G	0
6358	41	11	G	0
6359	42	11	G	0
6360	43	11	G	0
6361	44	11	G	0
6362	45	11	G	0
6364	47	11	G	0
6365	48	11	G	0
6367	50	11	G	0
6368	51	11	G	0
6369	1	12	G	0
6370	2	12	G	0
6371	3	12	G	0
6372	4	12	G	0
6373	5	12	G	0
6374	6	12	G	0
6375	7	12	G	0
6376	8	12	G	0
6377	9	12	G	0
6378	10	12	G	0
6379	11	12	G	0
6380	12	12	G	0
6381	13	12	G	0
6382	14	12	G	0
6383	15	12	G	0
6384	16	12	G	0
6385	17	12	G	0
6386	18	12	G	0
6388	20	12	G	0
6389	21	12	G	0
6391	23	12	G	0
6392	24	12	G	0
6393	25	12	G	0
6394	26	12	G	0
6395	27	12	G	0
6396	28	12	G	0
6397	29	12	G	0
6398	30	12	G	0
6399	31	12	G	0
6400	32	12	G	0
6401	33	12	G	0
6402	34	12	G	0
6403	35	12	G	0
6404	36	12	G	0
6405	38	12	G	0
6406	39	12	G	0
6407	40	12	G	0
6408	41	12	G	0
6409	42	12	G	0
6410	43	12	G	0
6411	44	12	G	0
6412	45	12	G	0
6413	46	12	G	0
6414	47	12	G	0
6415	48	12	G	0
6417	50	12	G	0
6418	51	12	G	0
6419	1	8	G	0
6420	2	8	G	0
6421	3	8	G	0
6422	4	8	G	0
6423	5	8	G	0
6424	6	8	G	0
6425	7	8	G	0
6426	8	8	G	0
6427	9	8	G	0
6428	10	8	G	0
6429	11	8	G	0
6430	12	8	G	0
6431	13	8	G	0
6432	14	8	G	0
6433	15	8	G	0
6434	16	8	G	0
6435	17	8	G	0
6436	18	8	G	0
6438	20	8	G	0
6439	21	8	G	0
6441	23	8	G	0
6442	24	8	G	0
6443	25	8	G	0
6444	26	8	G	0
6445	27	8	G	0
6446	28	8	G	0
6447	29	8	G	0
6448	30	8	G	0
6449	31	8	G	0
6450	32	8	G	0
6451	33	8	G	0
6452	34	8	G	0
6453	35	8	G	0
6454	36	8	G	0
6455	38	8	G	0
6456	39	8	G	0
6457	40	8	G	0
6458	41	8	G	0
6459	42	8	G	0
6460	43	8	G	0
6461	44	8	G	0
6462	45	8	G	0
6463	46	8	G	0
6464	47	8	G	0
6465	48	8	G	0
6467	50	8	G	0
6468	51	8	G	0
6337	19	11	G	21
6387	19	12	G	21
6469	1	10	G	0
6470	2	10	G	0
6471	3	10	G	0
6472	4	10	G	0
6473	5	10	G	0
6474	6	10	G	0
6475	7	10	G	0
6476	8	10	G	0
6477	9	10	G	0
6478	10	10	G	0
6479	11	10	G	0
6480	12	10	G	0
6481	13	10	G	0
6482	14	10	G	0
6483	15	10	G	0
6484	16	10	G	0
6485	17	10	G	0
6486	18	10	G	0
6488	20	10	G	0
6489	21	10	G	0
6491	23	10	G	0
6492	24	10	G	0
6493	25	10	G	0
6494	26	10	G	0
6495	27	10	G	0
6496	28	10	G	0
6497	29	10	G	0
6498	30	10	G	0
6499	31	10	G	0
6500	32	10	G	0
6501	33	10	G	0
6502	34	10	G	0
6503	35	10	G	0
6504	36	10	G	0
6505	38	10	G	0
6506	39	10	G	0
6507	40	10	G	0
6508	41	10	G	0
6509	42	10	G	0
6510	43	10	G	0
6511	44	10	G	0
6512	45	10	G	0
6513	46	10	G	0
6514	47	10	G	0
6515	48	10	G	0
6517	50	10	G	0
6518	51	10	G	0
6519	1	9	G	0
6520	2	9	G	0
6521	3	9	G	0
6522	4	9	G	0
6523	5	9	G	0
6525	7	9	G	0
6526	8	9	G	0
6527	9	9	G	0
6528	10	9	G	0
6529	11	9	G	0
6530	12	9	G	0
6531	13	9	G	0
6532	14	9	G	0
6533	15	9	G	0
6534	16	9	G	0
6535	17	9	G	0
6536	18	9	G	0
6538	20	9	G	0
6539	21	9	G	0
6541	23	9	G	0
6542	24	9	G	0
6543	25	9	G	0
6544	26	9	G	0
6545	27	9	G	0
6546	28	9	G	0
6547	29	9	G	0
6548	30	9	G	0
6549	31	9	G	0
6550	32	9	G	0
6551	33	9	G	0
6552	34	9	G	0
6553	35	9	G	0
6554	36	9	G	0
6555	38	9	G	0
6556	39	9	G	0
6557	40	9	G	0
6558	41	9	G	0
6559	42	9	G	0
6560	43	9	G	0
6561	44	9	G	0
6562	45	9	G	0
6563	46	9	G	0
6564	47	9	G	0
6565	48	9	G	0
6567	50	9	G	0
6568	51	9	G	0
6569	1	14	G	0
6570	2	14	G	0
6571	3	14	G	0
6572	4	14	G	0
6573	5	14	G	0
6574	6	14	G	0
6575	7	14	G	0
6576	8	14	G	0
6577	9	14	G	0
6578	10	14	G	0
6579	11	14	G	0
6580	12	14	G	0
6581	13	14	G	0
6582	14	14	G	0
6583	15	14	G	0
6584	16	14	G	0
6585	17	14	G	0
6586	18	14	G	0
6588	20	14	G	0
6589	21	14	G	0
6591	23	14	G	0
6592	24	14	G	0
6593	25	14	G	0
6594	26	14	G	0
6595	27	14	G	0
6596	28	14	G	0
6597	29	14	G	0
6598	30	14	G	0
6599	31	14	G	0
6600	32	14	G	0
6601	33	14	G	0
6602	34	14	G	0
6603	35	14	G	0
6604	36	14	G	0
6605	38	14	G	0
6606	39	14	G	0
6607	40	14	G	0
6608	41	14	G	0
6609	42	14	G	0
6610	43	14	G	0
6611	44	14	G	0
6612	45	14	G	0
6613	46	14	G	0
6614	47	14	G	0
6615	48	14	G	0
6617	50	14	G	0
6618	51	14	G	0
6619	1	13	GG	0
6620	2	13	GG	0
6621	3	13	GG	0
6622	4	13	GG	0
6623	5	13	GG	0
6624	6	13	GG	0
6625	7	13	GG	0
6626	8	13	GG	0
6627	9	13	GG	0
6628	10	13	GG	0
6629	11	13	GG	0
6537	19	9	G	21
6487	19	10	G	21
6630	12	13	GG	0
6631	13	13	GG	0
6632	14	13	GG	0
6633	15	13	GG	0
6634	16	13	GG	0
6635	17	13	GG	0
6636	18	13	GG	0
6638	20	13	GG	0
6639	21	13	GG	0
6641	23	13	GG	0
6642	24	13	GG	0
6643	25	13	GG	0
6645	27	13	GG	0
6646	28	13	GG	0
6647	29	13	GG	0
6648	30	13	GG	0
6649	31	13	GG	0
6650	32	13	GG	0
6651	33	13	GG	0
6652	34	13	GG	0
6653	35	13	GG	0
6654	36	13	GG	0
6655	38	13	GG	0
6656	39	13	GG	0
6657	40	13	GG	0
6658	41	13	GG	0
6659	42	13	GG	0
6660	43	13	GG	0
6661	44	13	GG	0
6662	45	13	GG	0
6663	46	13	GG	0
6664	47	13	GG	0
6665	48	13	GG	0
6667	50	13	GG	0
6668	51	13	GG	0
6669	1	7	GG	0
6670	2	7	GG	0
6671	3	7	GG	0
6672	4	7	GG	0
6673	5	7	GG	0
6674	6	7	GG	0
6675	7	7	GG	0
6676	8	7	GG	0
6677	9	7	GG	0
6678	10	7	GG	0
6679	11	7	GG	0
6680	12	7	GG	0
6681	13	7	GG	0
6682	14	7	GG	0
6683	15	7	GG	0
6685	17	7	GG	0
6686	18	7	GG	0
6688	20	7	GG	0
6689	21	7	GG	0
6691	23	7	GG	0
6692	24	7	GG	0
6693	25	7	GG	0
6694	26	7	GG	0
6695	27	7	GG	0
6696	28	7	GG	0
6697	29	7	GG	0
6698	30	7	GG	0
6699	31	7	GG	0
6700	32	7	GG	0
6701	33	7	GG	0
6702	34	7	GG	0
6703	35	7	GG	0
6704	36	7	GG	0
6705	38	7	GG	0
6706	39	7	GG	0
6707	40	7	GG	0
6708	41	7	GG	0
6709	42	7	GG	0
6710	43	7	GG	0
6711	44	7	GG	0
6712	45	7	GG	0
6713	46	7	GG	0
6714	47	7	GG	0
6715	48	7	GG	0
6717	50	7	GG	0
6718	51	7	GG	0
6719	1	11	GG	0
6720	2	11	GG	0
6721	3	11	GG	0
6722	4	11	GG	0
6723	5	11	GG	0
6724	6	11	GG	0
6725	7	11	GG	0
6726	8	11	GG	0
6727	9	11	GG	0
6728	10	11	GG	0
6729	11	11	GG	0
6730	12	11	GG	0
6731	13	11	GG	0
6732	14	11	GG	0
6733	15	11	GG	0
6734	16	11	GG	0
6735	17	11	GG	0
6736	18	11	GG	0
6738	20	11	GG	0
6739	21	11	GG	0
6741	23	11	GG	0
6742	24	11	GG	0
6743	25	11	GG	0
6744	26	11	GG	0
6745	27	11	GG	0
6746	28	11	GG	0
6747	29	11	GG	0
6748	30	11	GG	0
6749	31	11	GG	0
6750	32	11	GG	0
6751	33	11	GG	0
6752	34	11	GG	0
6753	35	11	GG	0
6754	36	11	GG	0
6755	38	11	GG	0
6756	39	11	GG	0
6757	40	11	GG	0
6758	41	11	GG	0
6759	42	11	GG	0
6760	43	11	GG	0
6761	44	11	GG	0
6762	45	11	GG	0
6763	46	11	GG	0
6764	47	11	GG	0
6765	48	11	GG	0
6767	50	11	GG	0
6768	51	11	GG	0
6769	1	12	GG	0
6770	2	12	GG	0
6771	3	12	GG	0
6772	4	12	GG	0
6773	5	12	GG	0
6774	6	12	GG	0
6775	7	12	GG	0
6776	8	12	GG	0
6777	9	12	GG	0
6778	10	12	GG	0
6779	11	12	GG	0
6780	12	12	GG	0
6781	13	12	GG	0
6782	14	12	GG	0
6783	15	12	GG	0
6784	16	12	GG	0
6785	17	12	GG	0
6786	18	12	GG	0
6788	20	12	GG	0
6789	21	12	GG	0
6791	23	12	GG	0
6640	22	13	GG	100
6687	19	7	GG	22
6737	19	11	GG	21
6787	19	12	GG	21
6792	24	12	GG	0
6793	25	12	GG	0
6794	26	12	GG	0
6795	27	12	GG	0
6796	28	12	GG	0
6797	29	12	GG	0
6798	30	12	GG	0
6799	31	12	GG	0
6800	32	12	GG	0
6801	33	12	GG	0
6802	34	12	GG	0
6803	35	12	GG	0
6804	36	12	GG	0
6805	38	12	GG	0
6806	39	12	GG	0
6807	40	12	GG	0
6808	41	12	GG	0
6809	42	12	GG	0
6810	43	12	GG	0
6811	44	12	GG	0
6812	45	12	GG	0
6813	46	12	GG	0
6814	47	12	GG	0
6815	48	12	GG	0
6817	50	12	GG	0
6818	51	12	GG	0
6819	1	8	GG	0
6820	2	8	GG	0
6821	3	8	GG	0
6822	4	8	GG	0
6823	5	8	GG	0
6824	6	8	GG	0
6825	7	8	GG	0
6826	8	8	GG	0
6827	9	8	GG	0
6828	10	8	GG	0
6829	11	8	GG	0
6830	12	8	GG	0
6831	13	8	GG	0
6832	14	8	GG	0
6833	15	8	GG	0
6834	16	8	GG	0
6835	17	8	GG	0
6836	18	8	GG	0
6838	20	8	GG	0
6839	21	8	GG	0
6841	23	8	GG	0
6842	24	8	GG	0
6843	25	8	GG	0
6844	26	8	GG	0
6845	27	8	GG	0
6846	28	8	GG	0
6847	29	8	GG	0
6848	30	8	GG	0
6849	31	8	GG	0
6850	32	8	GG	0
6851	33	8	GG	0
6852	34	8	GG	0
6853	35	8	GG	0
6854	36	8	GG	0
6855	38	8	GG	0
6856	39	8	GG	0
6857	40	8	GG	0
6858	41	8	GG	0
6859	42	8	GG	0
6860	43	8	GG	0
6861	44	8	GG	0
6862	45	8	GG	0
6863	46	8	GG	0
6864	47	8	GG	0
6865	48	8	GG	0
6867	50	8	GG	0
6868	51	8	GG	0
6869	1	10	GG	0
6870	2	10	GG	0
6871	3	10	GG	0
6872	4	10	GG	0
6873	5	10	GG	0
6874	6	10	GG	0
6875	7	10	GG	0
6876	8	10	GG	0
6877	9	10	GG	0
6878	10	10	GG	0
6879	11	10	GG	0
6880	12	10	GG	0
6881	13	10	GG	0
6882	14	10	GG	0
6883	15	10	GG	0
6884	16	10	GG	0
6885	17	10	GG	0
6886	18	10	GG	0
6888	20	10	GG	0
6889	21	10	GG	0
6891	23	10	GG	0
6892	24	10	GG	0
6893	25	10	GG	0
6894	26	10	GG	0
6895	27	10	GG	0
6896	28	10	GG	0
6897	29	10	GG	0
6898	30	10	GG	0
6899	31	10	GG	0
6900	32	10	GG	0
6901	33	10	GG	0
6902	34	10	GG	0
6903	35	10	GG	0
6904	36	10	GG	0
6905	38	10	GG	0
6906	39	10	GG	0
6907	40	10	GG	0
6908	41	10	GG	0
6909	42	10	GG	0
6910	43	10	GG	0
6911	44	10	GG	0
6912	45	10	GG	0
6913	46	10	GG	0
6914	47	10	GG	0
6915	48	10	GG	0
6917	50	10	GG	0
6918	51	10	GG	0
6919	1	9	GG	0
6920	2	9	GG	0
6921	3	9	GG	0
6922	4	9	GG	0
6923	5	9	GG	0
6924	6	9	GG	0
6925	7	9	GG	0
6926	8	9	GG	0
6927	9	9	GG	0
6928	10	9	GG	0
6929	11	9	GG	0
6930	12	9	GG	0
6931	13	9	GG	0
6932	14	9	GG	0
6933	15	9	GG	0
6934	16	9	GG	0
6935	17	9	GG	0
6936	18	9	GG	0
6938	20	9	GG	0
6939	21	9	GG	0
6941	23	9	GG	0
6942	24	9	GG	0
6943	25	9	GG	0
6944	26	9	GG	0
6945	27	9	GG	0
6946	28	9	GG	0
6947	29	9	GG	0
6948	30	9	GG	0
6949	31	9	GG	0
6950	32	9	GG	0
6951	33	9	GG	0
6952	34	9	GG	0
6937	19	9	GG	21
6887	19	10	GG	21
6953	35	9	GG	0
6954	36	9	GG	0
6955	38	9	GG	0
6956	39	9	GG	0
6957	40	9	GG	0
6958	41	9	GG	0
6959	42	9	GG	0
6960	43	9	GG	0
6961	44	9	GG	0
6962	45	9	GG	0
6963	46	9	GG	0
6964	47	9	GG	0
6965	48	9	GG	0
6967	50	9	GG	0
6968	51	9	GG	0
6969	1	14	GG	0
6970	2	14	GG	0
6971	3	14	GG	0
6972	4	14	GG	0
6973	5	14	GG	0
6974	6	14	GG	0
6975	7	14	GG	0
6976	8	14	GG	0
6977	9	14	GG	0
6978	10	14	GG	0
6979	11	14	GG	0
6980	12	14	GG	0
6981	13	14	GG	0
6982	14	14	GG	0
6983	15	14	GG	0
6984	16	14	GG	0
6985	17	14	GG	0
6986	18	14	GG	0
6988	20	14	GG	0
6989	21	14	GG	0
6991	23	14	GG	0
6992	24	14	GG	0
6993	25	14	GG	0
6994	26	14	GG	0
6995	27	14	GG	0
6996	28	14	GG	0
6997	29	14	GG	0
6998	30	14	GG	0
6999	31	14	GG	0
7000	32	14	GG	0
7001	33	14	GG	0
7002	34	14	GG	0
7003	35	14	GG	0
7005	38	14	GG	0
7006	39	14	GG	0
7007	40	14	GG	0
7008	41	14	GG	0
7009	42	14	GG	0
7010	43	14	GG	0
7011	44	14	GG	0
7012	45	14	GG	0
7013	46	14	GG	0
7014	47	14	GG	0
7015	48	14	GG	0
7017	50	14	GG	0
7018	51	14	GG	0
7019	1	13	EGG	0
7020	2	13	EGG	0
7021	3	13	EGG	0
7022	4	13	EGG	0
7023	5	13	EGG	0
7024	6	13	EGG	0
7025	7	13	EGG	0
7026	8	13	EGG	0
7027	9	13	EGG	0
7028	10	13	EGG	0
7029	11	13	EGG	0
7030	12	13	EGG	0
7031	13	13	EGG	0
7032	14	13	EGG	0
7033	15	13	EGG	0
7034	16	13	EGG	0
7035	17	13	EGG	0
7036	18	13	EGG	0
7038	20	13	EGG	0
7039	21	13	EGG	0
7041	23	13	EGG	0
7042	24	13	EGG	0
7043	25	13	EGG	0
7045	27	13	EGG	0
7046	28	13	EGG	0
7047	29	13	EGG	0
7048	30	13	EGG	0
7049	31	13	EGG	0
7050	32	13	EGG	0
7051	33	13	EGG	0
7052	34	13	EGG	0
7053	35	13	EGG	0
7054	36	13	EGG	0
7055	38	13	EGG	0
7056	39	13	EGG	0
7057	40	13	EGG	0
7058	41	13	EGG	0
7059	42	13	EGG	0
7060	43	13	EGG	0
7061	44	13	EGG	0
7062	45	13	EGG	0
7063	46	13	EGG	0
7064	47	13	EGG	0
7065	48	13	EGG	0
7067	50	13	EGG	0
7068	51	13	EGG	0
7069	1	7	EGG	0
7070	2	7	EGG	0
7071	3	7	EGG	0
7072	4	7	EGG	0
7073	5	7	EGG	0
7074	6	7	EGG	0
7075	7	7	EGG	0
7076	8	7	EGG	0
7077	9	7	EGG	0
7078	10	7	EGG	0
7079	11	7	EGG	0
7080	12	7	EGG	0
7081	13	7	EGG	0
7082	14	7	EGG	0
7083	15	7	EGG	0
7084	16	7	EGG	0
7085	17	7	EGG	0
7086	18	7	EGG	0
7088	20	7	EGG	0
7089	21	7	EGG	0
7091	23	7	EGG	0
7092	24	7	EGG	0
7093	25	7	EGG	0
7094	26	7	EGG	0
7095	27	7	EGG	0
7096	28	7	EGG	0
7097	29	7	EGG	0
7098	30	7	EGG	0
7099	31	7	EGG	0
7100	32	7	EGG	0
7101	33	7	EGG	0
7102	34	7	EGG	0
7103	35	7	EGG	0
7104	36	7	EGG	0
7105	38	7	EGG	0
7106	39	7	EGG	0
7107	40	7	EGG	0
7108	41	7	EGG	0
7109	42	7	EGG	0
7110	43	7	EGG	0
7111	44	7	EGG	0
7112	45	7	EGG	0
7113	46	7	EGG	0
7114	47	7	EGG	0
7040	22	13	EGG	100
7087	19	7	EGG	22
6987	19	14	GG	22
7115	48	7	EGG	0
7117	50	7	EGG	0
7118	51	7	EGG	0
7119	1	11	EGG	0
7120	2	11	EGG	0
7121	3	11	EGG	0
7122	4	11	EGG	0
7123	5	11	EGG	0
7124	6	11	EGG	0
7125	7	11	EGG	0
7126	8	11	EGG	0
7127	9	11	EGG	0
7128	10	11	EGG	0
7129	11	11	EGG	0
7130	12	11	EGG	0
7131	13	11	EGG	0
7132	14	11	EGG	0
7133	15	11	EGG	0
7134	16	11	EGG	0
7135	17	11	EGG	0
7136	18	11	EGG	0
7138	20	11	EGG	0
7139	21	11	EGG	0
7141	23	11	EGG	0
7142	24	11	EGG	0
7143	25	11	EGG	0
7144	26	11	EGG	0
7145	27	11	EGG	0
7146	28	11	EGG	0
7147	29	11	EGG	0
7148	30	11	EGG	0
7149	31	11	EGG	0
7150	32	11	EGG	0
7151	33	11	EGG	0
7152	34	11	EGG	0
7153	35	11	EGG	0
7154	36	11	EGG	0
7155	38	11	EGG	0
7156	39	11	EGG	0
7157	40	11	EGG	0
7158	41	11	EGG	0
7159	42	11	EGG	0
7160	43	11	EGG	0
7161	44	11	EGG	0
7162	45	11	EGG	0
7163	46	11	EGG	0
7165	48	11	EGG	0
7167	50	11	EGG	0
7168	51	11	EGG	0
7169	1	12	EGG	0
7170	2	12	EGG	0
7171	3	12	EGG	0
7172	4	12	EGG	0
7173	5	12	EGG	0
7174	6	12	EGG	0
7175	7	12	EGG	0
7176	8	12	EGG	0
7177	9	12	EGG	0
7178	10	12	EGG	0
7179	11	12	EGG	0
7180	12	12	EGG	0
7181	13	12	EGG	0
7182	14	12	EGG	0
7183	15	12	EGG	0
7184	16	12	EGG	0
7185	17	12	EGG	0
7186	18	12	EGG	0
7188	20	12	EGG	0
7189	21	12	EGG	0
7191	23	12	EGG	0
7192	24	12	EGG	0
7193	25	12	EGG	0
7194	26	12	EGG	0
7195	27	12	EGG	0
7196	28	12	EGG	0
7197	29	12	EGG	0
7198	30	12	EGG	0
7199	31	12	EGG	0
7200	32	12	EGG	0
7201	33	12	EGG	0
7202	34	12	EGG	0
7203	35	12	EGG	0
7204	36	12	EGG	0
7205	38	12	EGG	0
7206	39	12	EGG	0
7207	40	12	EGG	0
7208	41	12	EGG	0
7209	42	12	EGG	0
7210	43	12	EGG	0
7211	44	12	EGG	0
7212	45	12	EGG	0
7213	46	12	EGG	0
7214	47	12	EGG	0
7215	48	12	EGG	0
7217	50	12	EGG	0
7218	51	12	EGG	0
7219	1	8	EGG	0
7220	2	8	EGG	0
7221	3	8	EGG	0
7222	4	8	EGG	0
7223	5	8	EGG	0
7224	6	8	EGG	0
7225	7	8	EGG	0
7226	8	8	EGG	0
7227	9	8	EGG	0
7228	10	8	EGG	0
7229	11	8	EGG	0
7230	12	8	EGG	0
7231	13	8	EGG	0
7232	14	8	EGG	0
7233	15	8	EGG	0
7234	16	8	EGG	0
7235	17	8	EGG	0
7236	18	8	EGG	0
7238	20	8	EGG	0
7239	21	8	EGG	0
7241	23	8	EGG	0
7242	24	8	EGG	0
7243	25	8	EGG	0
7244	26	8	EGG	0
7245	27	8	EGG	0
7246	28	8	EGG	0
7247	29	8	EGG	0
7248	30	8	EGG	0
7249	31	8	EGG	0
7250	32	8	EGG	0
7251	33	8	EGG	0
7252	34	8	EGG	0
7253	35	8	EGG	0
7254	36	8	EGG	0
7255	38	8	EGG	0
7256	39	8	EGG	0
7257	40	8	EGG	0
7258	41	8	EGG	0
7259	42	8	EGG	0
7260	43	8	EGG	0
7261	44	8	EGG	0
7262	45	8	EGG	0
7263	46	8	EGG	0
7264	47	8	EGG	0
7265	48	8	EGG	0
7267	50	8	EGG	0
7268	51	8	EGG	0
7269	1	10	EGG	0
7270	2	10	EGG	0
7271	3	10	EGG	0
7272	4	10	EGG	0
7273	5	10	EGG	0
7274	6	10	EGG	0
7275	7	10	EGG	0
7276	8	10	EGG	0
7277	9	10	EGG	0
7137	19	11	EGG	21
7187	19	12	EGG	21
7278	10	10	EGG	0
7279	11	10	EGG	0
7280	12	10	EGG	0
7281	13	10	EGG	0
7282	14	10	EGG	0
7283	15	10	EGG	0
7284	16	10	EGG	0
7285	17	10	EGG	0
7286	18	10	EGG	0
7288	20	10	EGG	0
7289	21	10	EGG	0
7291	23	10	EGG	0
7292	24	10	EGG	0
7293	25	10	EGG	0
7294	26	10	EGG	0
7295	27	10	EGG	0
7296	28	10	EGG	0
7297	29	10	EGG	0
7298	30	10	EGG	0
7299	31	10	EGG	0
7300	32	10	EGG	0
7301	33	10	EGG	0
7302	34	10	EGG	0
7303	35	10	EGG	0
7304	36	10	EGG	0
7305	38	10	EGG	0
7306	39	10	EGG	0
7307	40	10	EGG	0
7308	41	10	EGG	0
7309	42	10	EGG	0
7310	43	10	EGG	0
7311	44	10	EGG	0
7312	45	10	EGG	0
7313	46	10	EGG	0
7314	47	10	EGG	0
7315	48	10	EGG	0
7317	50	10	EGG	0
7318	51	10	EGG	0
7319	1	9	EGG	0
7320	2	9	EGG	0
7321	3	9	EGG	0
7322	4	9	EGG	0
7323	5	9	EGG	0
7324	6	9	EGG	0
7325	7	9	EGG	0
7326	8	9	EGG	0
7327	9	9	EGG	0
7328	10	9	EGG	0
7329	11	9	EGG	0
7330	12	9	EGG	0
7331	13	9	EGG	0
7332	14	9	EGG	0
7333	15	9	EGG	0
7334	16	9	EGG	0
7335	17	9	EGG	0
7336	18	9	EGG	0
7338	20	9	EGG	0
7339	21	9	EGG	0
7341	23	9	EGG	0
7342	24	9	EGG	0
7343	25	9	EGG	0
7344	26	9	EGG	0
7345	27	9	EGG	0
7346	28	9	EGG	0
7347	29	9	EGG	0
7348	30	9	EGG	0
7349	31	9	EGG	0
7350	32	9	EGG	0
7351	33	9	EGG	0
7352	34	9	EGG	0
7353	35	9	EGG	0
7354	36	9	EGG	0
7355	38	9	EGG	0
7356	39	9	EGG	0
7357	40	9	EGG	0
7358	41	9	EGG	0
7359	42	9	EGG	0
7360	43	9	EGG	0
7361	44	9	EGG	0
7362	45	9	EGG	0
7363	46	9	EGG	0
7364	47	9	EGG	0
7365	48	9	EGG	0
7367	50	9	EGG	0
7368	51	9	EGG	0
7369	1	14	EGG	0
7370	2	14	EGG	0
7371	3	14	EGG	0
7372	4	14	EGG	0
7373	5	14	EGG	0
7374	6	14	EGG	0
7375	7	14	EGG	0
7376	8	14	EGG	0
7377	9	14	EGG	0
7378	10	14	EGG	0
7379	11	14	EGG	0
7380	12	14	EGG	0
7381	13	14	EGG	0
7382	14	14	EGG	0
7383	15	14	EGG	0
7384	16	14	EGG	0
7385	17	14	EGG	0
7386	18	14	EGG	0
7388	20	14	EGG	0
7389	21	14	EGG	0
7391	23	14	EGG	0
7392	24	14	EGG	0
7393	25	14	EGG	0
7394	26	14	EGG	0
7395	27	14	EGG	0
7396	28	14	EGG	0
7397	29	14	EGG	0
7398	30	14	EGG	0
7399	31	14	EGG	0
7400	32	14	EGG	0
7401	33	14	EGG	0
7402	34	14	EGG	0
7403	35	14	EGG	0
7404	36	14	EGG	0
7405	38	14	EGG	0
7406	39	14	EGG	0
7407	40	14	EGG	0
7408	41	14	EGG	0
7409	42	14	EGG	0
7410	43	14	EGG	0
7411	44	14	EGG	0
7412	45	14	EGG	0
7413	46	14	EGG	0
7414	47	14	EGG	0
7415	48	14	EGG	0
7417	50	14	EGG	0
7418	51	14	EGG	0
7390	22	14	EGG	100
7290	22	10	EGG	100
7340	22	9	EGG	100
7337	19	9	EGG	21
3237	19	8	08	21
2837	19	8	06	21
7387	19	14	EGG	22
3637	19	8	10	19
415	37	8	EGG	79
407	37	8	GG	79
399	37	8	G	79
2437	19	8	04	21
4037	19	8	12	20
7287	19	10	EGG	21
1273	26	15	26	0
1272	26	15	25	0
1271	26	15	24	0
569	26	1	N/A	0
570	26	2	N/A	0
572	26	4	N/A	0
573	26	5	N/A	0
571	26	3	N/A	0
3444	26	13	10	6
1269	26	15	22	6
1844	26	13	02	20
3844	26	13	12	9
1270	26	15	23	9
307	37	13	02	35
315	37	13	04	22
7237	19	8	EGG	20
6837	19	8	GG	20
6437	19	8	G	20
6037	19	8	M	20
5637	19	8	P	20
5237	19	8	PP	20
4837	19	8	16	3
4437	19	8	14	21
323	37	13	06	66
331	37	13	08	66
2244	26	13	04	10
2644	26	13	06	10
3044	26	13	08	10
4244	26	13	14	10
4644	26	13	16	10
5044	26	13	PP	10
5444	26	13	P	10
5844	26	13	M	10
6244	26	13	G	10
6644	26	13	GG	10
7044	26	13	EGG	10
\.


--
-- Data for Name: estoque_tamanhos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.estoque_tamanhos (id, produto_id, tamanho, quantidade) FROM stdin;
\.


--
-- Data for Name: etapas_ensino; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.etapas_ensino (id, nome) FROM stdin;
1	CRECHE I
2	CRECHE II
3	PRE I
4	PRE II
5	1º ANO
6	2º ANO
7	3º ANO
8	4º ANO
9	5º ANO
10	6º ANO
11	7º ANO
12	8º ANO
13	9º ANO
14	EJA I
15	EJA II
16	EJA III
17	EJA IV
18	EJA V
19	EJA VI
20	EJA VII
21	EJA VIII
22	EJA IX
\.


--
-- Data for Name: grade_horaria; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.grade_horaria (id, turma_id, professor_id, dia_semana, horario_inicio, horario_fim, disciplina) FROM stdin;
\.


--
-- Data for Name: historico; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.historico (id, data, usuario_id, acao, tipo_historico, quantidade_total, observacoes, local_id, tipo) FROM stdin;
55	2026-05-04 14:27:25.913482	8	ENTRADA DE ESTOQUE	PRINCIPAL	1400	Entrada via painel operacional (Grade Padronizada)	37	ENTRADA
56	2026-05-04 14:28:42.185377	6	AUTORIZACAO PEDIDO	PRINCIPAL	1400	Saída autorizada para Pedido #38	37	SAIDA
57	2026-05-04 15:02:41.908569	8	ENTRADA DE ESTOQUE	PRINCIPAL	1400	Entrada via painel operacional (Grade Padronizada)	37	ENTRADA
58	2026-05-04 15:04:28.557673	8	ENTRADA DE ESTOQUE	PRINCIPAL	12000	Entrada via painel operacional (Grade Padronizada)	37	ENTRADA
59	2026-05-04 15:04:48.883643	6	AUTORIZACAO PEDIDO	PRINCIPAL	13400	Saída autorizada para Pedido #39	37	SAIDA
60	2026-05-04 15:31:02.412463	8	ENTRADA DE ESTOQUE	PRINCIPAL	600	Entrada via painel operacional (Grade Padronizada)	37	ENTRADA
61	2026-05-04 15:32:43.435439	6	PEDIDO	PRINCIPAL	250	Pedido de Saída Gerado #40	37	SAIDA
62	2026-05-04 15:33:18.915245	6	PEDIDO	PRINCIPAL	10	Pedido de Saída Gerado #41	37	SAIDA
63	2026-05-05 14:04:03.151268	8	ENTRADA DE ESTOQUE	PRINCIPAL	13398	Entrada via painel operacional (Grade Padronizada)	37	ENTRADA
64	2026-05-05 14:10:09.01087	6	AUTORIZACAO PEDIDO	PRINCIPAL	2680	Saída autorizada para Pedido #43	37	SAIDA
65	2026-05-05 14:32:27.682282	6	PEDIDO	PRINCIPAL	50	Pedido de Saída Gerado #44	37	SAIDA
66	2026-05-05 14:52:05.103641	6	PEDIDO	PRINCIPAL	134	Pedido de Saída Gerado #45	37	SAIDA
67	2026-05-05 14:58:01.866611	6	PEDIDO	PRINCIPAL	38	Pedido de Saída Gerado #46	37	SAIDA
68	2026-05-05 15:01:41.624562	6	PEDIDO	PRINCIPAL	14	Pedido de Saída Gerado #47	37	SAIDA
69	2026-05-05 16:30:46.360011	6	PEDIDO	PRINCIPAL	14	Pedido de Saída Gerado #51	37	SAIDA
70	2026-05-05 16:31:06.3712	6	AUTORIZACAO PEDIDO	PRINCIPAL	14	Saída autorizada para Pedido #48	37	SAIDA
71	2026-05-05 16:31:11.361164	6	AUTORIZACAO PEDIDO	PRINCIPAL	19	Saída autorizada para Pedido #50	37	SAIDA
72	2026-05-05 20:43:04.289014	6	AUTORIZACAO PEDIDO	PRINCIPAL	2	Saída autorizada para Pedido #52	37	SAIDA
73	2026-05-05 21:26:26.532274	6	AUTORIZACAO PEDIDO	PRINCIPAL	4	Saída autorizada para Pedido #53	37	SAIDA
74	2026-05-06 15:42:06.879208	6	AUTORIZACAO PEDIDO	PRINCIPAL	300	Saída autorizada para Pedido #54	37	SAIDA
75	2026-05-06 15:45:25.167606	6	AUTORIZACAO PEDIDO	PRINCIPAL	10	Saída autorizada para Pedido #55	37	SAIDA
76	2026-06-26 16:04:20.005878	107	PEDIDO	PRINCIPAL	35	Pedido de Saída Gerado #57	37	SAIDA
77	2026-06-30 11:32:35.418979	6	PEDIDO	PRINCIPAL	347	Pedido de Saída Gerado #58	37	SAIDA
\.


--
-- Data for Name: historico_detalhes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.historico_detalhes (id, historico_id, produto_id, tamanho, quantidade, tipo_produto) FROM stdin;
1177	55	13	10	100	UNIFORMES
1178	55	13	12	100	UNIFORMES
1179	55	13	14	100	UNIFORMES
1180	55	13	16	100	UNIFORMES
1181	55	13	PP	100	UNIFORMES
1182	55	13	P	100	UNIFORMES
1183	55	13	M	100	UNIFORMES
1184	55	13	G	100	UNIFORMES
1185	55	13	GG	100	UNIFORMES
1186	55	13	EGG	100	UNIFORMES
1187	55	13	02	100	UNIFORMES
1188	55	13	04	100	UNIFORMES
1189	55	13	06	100	UNIFORMES
1190	55	13	08	100	UNIFORMES
1191	56	13	EGG	100	UNIFORMES
1192	56	13	GG	100	UNIFORMES
1193	56	13	G	100	UNIFORMES
1194	56	13	M	100	UNIFORMES
1195	56	13	P	100	UNIFORMES
1196	56	13	PP	100	UNIFORMES
1197	56	13	16	100	UNIFORMES
1198	56	13	14	100	UNIFORMES
1199	56	13	12	100	UNIFORMES
1200	56	13	10	100	UNIFORMES
1201	56	13	08	100	UNIFORMES
1202	56	13	06	100	UNIFORMES
1203	56	13	04	100	UNIFORMES
1204	56	13	02	100	UNIFORMES
1205	57	13	10	100	UNIFORMES
1206	57	13	12	100	UNIFORMES
1207	57	13	14	100	UNIFORMES
1208	57	13	16	100	UNIFORMES
1209	57	13	PP	100	UNIFORMES
1210	57	13	P	100	UNIFORMES
1211	57	13	M	100	UNIFORMES
1212	57	13	G	100	UNIFORMES
1213	57	13	GG	100	UNIFORMES
1214	57	13	EGG	100	UNIFORMES
1215	57	13	02	100	UNIFORMES
1216	57	13	04	100	UNIFORMES
1217	57	13	06	100	UNIFORMES
1218	57	13	08	100	UNIFORMES
1219	58	7	10	100	UNIFORMES
1220	58	7	12	100	UNIFORMES
1221	58	7	14	100	UNIFORMES
1222	58	7	16	100	UNIFORMES
1223	58	7	02	100	UNIFORMES
1224	58	7	04	100	UNIFORMES
1225	58	7	06	100	UNIFORMES
1226	58	7	08	100	UNIFORMES
1227	58	7	PP	100	UNIFORMES
1228	58	7	P	100	UNIFORMES
1229	58	7	M	100	UNIFORMES
1230	58	7	G	100	UNIFORMES
1231	58	7	GG	100	UNIFORMES
1232	58	7	EGG	100	UNIFORMES
1233	58	8	10	100	UNIFORMES
1234	58	8	12	100	UNIFORMES
1235	58	8	14	100	UNIFORMES
1236	58	8	16	100	UNIFORMES
1237	58	8	02	100	UNIFORMES
1238	58	8	04	100	UNIFORMES
1239	58	8	06	100	UNIFORMES
1240	58	8	08	100	UNIFORMES
1241	58	8	PP	100	UNIFORMES
1242	58	8	P	100	UNIFORMES
1243	58	8	M	100	UNIFORMES
1244	58	8	G	100	UNIFORMES
1245	58	8	GG	100	UNIFORMES
1246	58	8	EGG	100	UNIFORMES
1247	58	9	10	100	UNIFORMES
1248	58	9	12	100	UNIFORMES
1249	58	9	14	100	UNIFORMES
1250	58	9	16	100	UNIFORMES
1251	58	9	02	100	UNIFORMES
1252	58	9	04	100	UNIFORMES
1253	58	9	06	100	UNIFORMES
1254	58	9	08	100	UNIFORMES
1255	58	9	PP	100	UNIFORMES
1256	58	9	P	100	UNIFORMES
1257	58	9	M	100	UNIFORMES
1258	58	9	G	100	UNIFORMES
1259	58	9	GG	100	UNIFORMES
1260	58	9	EGG	100	UNIFORMES
1261	58	10	10	100	UNIFORMES
1262	58	10	12	100	UNIFORMES
1263	58	10	14	100	UNIFORMES
1264	58	10	16	100	UNIFORMES
1265	58	10	02	100	UNIFORMES
1266	58	10	04	100	UNIFORMES
1267	58	10	06	100	UNIFORMES
1268	58	10	08	100	UNIFORMES
1269	58	10	PP	100	UNIFORMES
1270	58	10	P	100	UNIFORMES
1271	58	10	M	100	UNIFORMES
1272	58	10	G	100	UNIFORMES
1273	58	10	GG	100	UNIFORMES
1274	58	10	EGG	100	UNIFORMES
1275	58	11	10	100	UNIFORMES
1276	58	11	12	100	UNIFORMES
1277	58	11	14	100	UNIFORMES
1278	58	11	16	100	UNIFORMES
1279	58	11	02	100	UNIFORMES
1280	58	11	04	100	UNIFORMES
1281	58	11	06	100	UNIFORMES
1282	58	11	08	100	UNIFORMES
1283	58	11	PP	100	UNIFORMES
1284	58	11	P	100	UNIFORMES
1285	58	11	M	100	UNIFORMES
1286	58	11	G	100	UNIFORMES
1287	58	11	GG	100	UNIFORMES
1288	58	11	EGG	100	UNIFORMES
1289	58	12	10	100	UNIFORMES
1290	58	12	12	100	UNIFORMES
1291	58	12	14	100	UNIFORMES
1292	58	12	16	100	UNIFORMES
1293	58	12	02	100	UNIFORMES
1294	58	12	04	100	UNIFORMES
1295	58	12	06	100	UNIFORMES
1296	58	12	08	100	UNIFORMES
1297	58	12	PP	100	UNIFORMES
1298	58	12	P	100	UNIFORMES
1299	58	12	M	100	UNIFORMES
1300	58	12	G	100	UNIFORMES
1301	58	12	GG	100	UNIFORMES
1302	58	12	EGG	100	UNIFORMES
1303	58	14	10	100	UNIFORMES
1304	58	14	12	100	UNIFORMES
1305	58	14	14	100	UNIFORMES
1306	58	14	16	100	UNIFORMES
1307	58	14	04	100	UNIFORMES
1308	58	14	06	100	UNIFORMES
1309	58	14	08	100	UNIFORMES
1310	58	14	PP	100	UNIFORMES
1311	58	14	P	100	UNIFORMES
1312	58	14	M	100	UNIFORMES
1313	58	14	G	100	UNIFORMES
1314	58	14	GG	100	UNIFORMES
1315	58	14	EGG	100	UNIFORMES
1316	58	14	02	100	UNIFORMES
1317	58	15	22	100	UNIFORMES
1318	58	15	23	100	UNIFORMES
1319	58	15	24	100	UNIFORMES
1320	58	15	25	100	UNIFORMES
1321	58	15	26	100	UNIFORMES
1322	58	15	27	100	UNIFORMES
1323	58	15	28	100	UNIFORMES
1324	58	15	29	100	UNIFORMES
1325	58	15	30	100	UNIFORMES
1326	58	15	31	100	UNIFORMES
1327	58	15	32	100	UNIFORMES
1328	58	15	33	100	UNIFORMES
1329	58	15	34	100	UNIFORMES
1330	58	15	35	100	UNIFORMES
1331	58	15	36	100	UNIFORMES
1332	58	15	37	100	UNIFORMES
1333	58	15	38	100	UNIFORMES
1334	58	15	39	100	UNIFORMES
1335	58	15	40	100	UNIFORMES
1336	58	15	41	100	UNIFORMES
1337	58	15	42	100	UNIFORMES
1338	58	15	43	100	UNIFORMES
1339	59	13	02	100	UNIFORMES
1340	59	13	04	100	UNIFORMES
1341	59	13	06	100	UNIFORMES
1342	59	13	08	100	UNIFORMES
1343	59	13	10	100	UNIFORMES
1344	59	13	12	100	UNIFORMES
1345	59	13	14	100	UNIFORMES
1346	59	13	16	100	UNIFORMES
1347	59	13	PP	100	UNIFORMES
1348	59	13	P	100	UNIFORMES
1349	59	13	M	100	UNIFORMES
1350	59	13	G	100	UNIFORMES
1351	59	13	GG	100	UNIFORMES
1352	59	13	EGG	100	UNIFORMES
1353	59	14	02	100	UNIFORMES
1354	59	14	04	100	UNIFORMES
1355	59	14	06	100	UNIFORMES
1356	59	14	08	100	UNIFORMES
1357	59	14	10	100	UNIFORMES
1358	59	14	12	100	UNIFORMES
1359	59	14	14	100	UNIFORMES
1360	59	14	16	100	UNIFORMES
1361	59	14	PP	100	UNIFORMES
1362	59	14	P	100	UNIFORMES
1363	59	14	M	100	UNIFORMES
1364	59	14	G	100	UNIFORMES
1365	59	14	GG	100	UNIFORMES
1366	59	14	EGG	100	UNIFORMES
1367	59	7	02	100	UNIFORMES
1368	59	7	04	100	UNIFORMES
1369	59	7	06	100	UNIFORMES
1370	59	7	08	100	UNIFORMES
1371	59	7	10	100	UNIFORMES
1372	59	7	12	100	UNIFORMES
1373	59	7	14	100	UNIFORMES
1374	59	7	16	100	UNIFORMES
1375	59	7	PP	100	UNIFORMES
1376	59	7	P	100	UNIFORMES
1377	59	7	M	100	UNIFORMES
1378	59	7	G	100	UNIFORMES
1379	59	7	GG	100	UNIFORMES
1380	59	7	EGG	100	UNIFORMES
1381	59	11	02	100	UNIFORMES
1382	59	11	04	100	UNIFORMES
1383	59	11	06	100	UNIFORMES
1384	59	11	08	100	UNIFORMES
1385	59	11	10	100	UNIFORMES
1386	59	11	12	100	UNIFORMES
1387	59	11	14	100	UNIFORMES
1388	59	11	16	100	UNIFORMES
1389	59	11	PP	100	UNIFORMES
1390	59	11	P	100	UNIFORMES
1391	59	11	M	100	UNIFORMES
1392	59	11	G	100	UNIFORMES
1393	59	11	GG	100	UNIFORMES
1394	59	11	EGG	100	UNIFORMES
1395	59	12	02	100	UNIFORMES
1396	59	12	04	100	UNIFORMES
1397	59	12	06	100	UNIFORMES
1398	59	12	08	100	UNIFORMES
1399	59	12	10	100	UNIFORMES
1400	59	12	12	100	UNIFORMES
1401	59	12	14	100	UNIFORMES
1402	59	12	16	100	UNIFORMES
1403	59	12	PP	100	UNIFORMES
1404	59	12	P	100	UNIFORMES
1405	59	12	M	100	UNIFORMES
1406	59	12	G	100	UNIFORMES
1407	59	12	GG	100	UNIFORMES
1408	59	12	EGG	100	UNIFORMES
1409	59	8	02	100	UNIFORMES
1410	59	8	04	100	UNIFORMES
1411	59	8	06	100	UNIFORMES
1412	59	8	08	100	UNIFORMES
1413	59	8	10	100	UNIFORMES
1414	59	8	12	100	UNIFORMES
1415	59	8	14	100	UNIFORMES
1416	59	8	16	100	UNIFORMES
1417	59	8	PP	100	UNIFORMES
1418	59	8	P	100	UNIFORMES
1419	59	8	M	100	UNIFORMES
1420	59	8	G	100	UNIFORMES
1421	59	8	GG	100	UNIFORMES
1422	59	8	EGG	100	UNIFORMES
1423	59	10	02	100	UNIFORMES
1424	59	10	04	100	UNIFORMES
1425	59	10	06	100	UNIFORMES
1426	59	10	08	100	UNIFORMES
1427	59	10	10	100	UNIFORMES
1428	59	10	12	100	UNIFORMES
1429	59	10	14	100	UNIFORMES
1430	59	10	16	100	UNIFORMES
1431	59	10	PP	100	UNIFORMES
1432	59	10	P	100	UNIFORMES
1433	59	10	M	100	UNIFORMES
1434	59	10	G	100	UNIFORMES
1435	59	10	GG	100	UNIFORMES
1436	59	10	EGG	100	UNIFORMES
1437	59	9	02	100	UNIFORMES
1438	59	9	04	100	UNIFORMES
1439	59	9	06	100	UNIFORMES
1440	59	9	08	100	UNIFORMES
1441	59	9	10	100	UNIFORMES
1442	59	9	12	100	UNIFORMES
1443	59	9	14	100	UNIFORMES
1444	59	9	16	100	UNIFORMES
1445	59	9	PP	100	UNIFORMES
1446	59	9	P	100	UNIFORMES
1447	59	9	M	100	UNIFORMES
1448	59	9	G	100	UNIFORMES
1449	59	9	GG	100	UNIFORMES
1450	59	9	EGG	100	UNIFORMES
1451	59	15	22	100	UNIFORMES
1452	59	15	23	100	UNIFORMES
1453	59	15	24	100	UNIFORMES
1454	59	15	25	100	UNIFORMES
1455	59	15	26	100	UNIFORMES
1456	59	15	27	100	UNIFORMES
1457	59	15	28	100	UNIFORMES
1458	59	15	29	100	UNIFORMES
1459	59	15	30	100	UNIFORMES
1460	59	15	31	100	UNIFORMES
1461	59	15	32	100	UNIFORMES
1462	59	15	33	100	UNIFORMES
1463	59	15	34	100	UNIFORMES
1464	59	15	35	100	UNIFORMES
1465	59	15	36	100	UNIFORMES
1466	59	15	37	100	UNIFORMES
1467	59	15	38	100	UNIFORMES
1468	59	15	39	100	UNIFORMES
1469	59	15	40	100	UNIFORMES
1470	59	15	41	100	UNIFORMES
1471	59	15	42	100	UNIFORMES
1472	59	15	43	100	UNIFORMES
1473	60	1	N/A	100	MATERIAL
1474	60	2	N/A	100	MATERIAL
1475	60	3	N/A	100	MATERIAL
1476	60	4	N/A	100	MATERIAL
1477	60	5	N/A	100	MATERIAL
1478	60	6	N/A	100	MATERIAL
1479	61	1	N/A	50	MATERIAL
1480	61	2	N/A	50	MATERIAL
1481	61	3	N/A	50	MATERIAL
1482	61	4	N/A	50	MATERIAL
1483	61	5	N/A	50	MATERIAL
1484	62	1	N/A	10	MATERIAL
1485	63	7	10	100	UNIFORMES
1486	63	7	12	100	UNIFORMES
1487	63	7	14	100	UNIFORMES
1488	63	7	16	100	UNIFORMES
1489	63	7	02	100	UNIFORMES
1490	63	7	04	100	UNIFORMES
1491	63	7	06	100	UNIFORMES
1492	63	7	PP	100	UNIFORMES
1493	63	7	P	100	UNIFORMES
1494	63	7	M	100	UNIFORMES
1495	63	7	G	100	UNIFORMES
1496	63	7	GG	100	UNIFORMES
1497	63	7	EGG	100	UNIFORMES
1498	63	7	08	100	UNIFORMES
1499	63	8	10	100	UNIFORMES
1500	63	8	12	100	UNIFORMES
1501	63	8	14	100	UNIFORMES
1502	63	8	16	100	UNIFORMES
1503	63	8	02	100	UNIFORMES
1504	63	8	04	100	UNIFORMES
1505	63	8	06	100	UNIFORMES
1506	63	8	08	100	UNIFORMES
1507	63	8	PP	100	UNIFORMES
1508	63	8	P	100	UNIFORMES
1509	63	8	M	100	UNIFORMES
1510	63	8	G	100	UNIFORMES
1511	63	8	GG	100	UNIFORMES
1512	63	8	EGG	100	UNIFORMES
1513	63	9	10	100	UNIFORMES
1514	63	9	12	100	UNIFORMES
1515	63	9	14	100	UNIFORMES
1516	63	9	16	100	UNIFORMES
1517	63	9	02	100	UNIFORMES
1518	63	9	04	100	UNIFORMES
1519	63	9	08	100	UNIFORMES
1520	63	9	PP	100	UNIFORMES
1521	63	9	P	100	UNIFORMES
1522	63	9	M	100	UNIFORMES
1523	63	9	G	100	UNIFORMES
1524	63	9	GG	100	UNIFORMES
1525	63	9	EGG	100	UNIFORMES
1526	63	9	06	100	UNIFORMES
1527	63	10	10	100	UNIFORMES
1528	63	10	12	100	UNIFORMES
1529	63	10	14	100	UNIFORMES
1530	63	10	16	100	UNIFORMES
1531	63	10	02	100	UNIFORMES
1532	63	10	04	100	UNIFORMES
1533	63	10	PP	100	UNIFORMES
1534	63	10	P	100	UNIFORMES
1535	63	10	M	100	UNIFORMES
1536	63	10	G	100	UNIFORMES
1537	63	10	GG	100	UNIFORMES
1538	63	10	EGG	100	UNIFORMES
1539	63	10	06	100	UNIFORMES
1540	63	10	08	100	UNIFORMES
1541	63	11	10	100	UNIFORMES
1542	63	11	12	100	UNIFORMES
1543	63	11	14	100	UNIFORMES
1544	63	11	16	100	UNIFORMES
1545	63	11	02	100	UNIFORMES
1546	63	11	04	100	UNIFORMES
1547	63	11	06	100	UNIFORMES
1548	63	11	PP	100	UNIFORMES
1549	63	11	P	100	UNIFORMES
1550	63	11	M	100	UNIFORMES
1551	63	11	G	100	UNIFORMES
1552	63	11	GG	100	UNIFORMES
1553	63	11	EGG	100	UNIFORMES
1554	63	11	08	100	UNIFORMES
1555	63	12	10	100	UNIFORMES
1556	63	12	12	100	UNIFORMES
1557	63	12	14	100	UNIFORMES
1558	63	12	16	100	UNIFORMES
1559	63	12	02	100	UNIFORMES
1560	63	12	04	100	UNIFORMES
1561	63	12	PP	100	UNIFORMES
1562	63	12	P	100	UNIFORMES
1563	63	12	M	100	UNIFORMES
1564	63	12	G	100	UNIFORMES
1565	63	12	GG	100	UNIFORMES
1566	63	12	EGG	100	UNIFORMES
1567	63	12	06	100	UNIFORMES
1568	63	12	08	100	UNIFORMES
1569	63	13	10	100	UNIFORMES
1570	63	13	12	100	UNIFORMES
1571	63	13	14	100	UNIFORMES
1572	63	13	16	100	UNIFORMES
1573	63	13	PP	100	UNIFORMES
1574	63	13	P	100	UNIFORMES
1575	63	13	M	100	UNIFORMES
1576	63	13	G	100	UNIFORMES
1577	63	13	GG	100	UNIFORMES
1578	63	13	EGG	100	UNIFORMES
1579	63	13	02	100	UNIFORMES
1580	63	13	04	100	UNIFORMES
1581	63	13	06	100	UNIFORMES
1582	63	13	08	100	UNIFORMES
1583	63	14	10	100	UNIFORMES
1584	63	14	12	100	UNIFORMES
1585	63	14	14	100	UNIFORMES
1586	63	14	16	100	UNIFORMES
1587	63	14	04	100	UNIFORMES
1588	63	14	08	100	UNIFORMES
1589	63	14	PP	100	UNIFORMES
1590	63	14	P	100	UNIFORMES
1591	63	14	M	100	UNIFORMES
1592	63	14	G	99	UNIFORMES
1593	63	14	GG	100	UNIFORMES
1594	63	14	EGG	100	UNIFORMES
1595	63	14	02	100	UNIFORMES
1596	63	14	06	100	UNIFORMES
1597	63	15	22	100	UNIFORMES
1598	63	15	23	100	UNIFORMES
1599	63	15	24	100	UNIFORMES
1600	63	15	25	100	UNIFORMES
1601	63	15	26	100	UNIFORMES
1602	63	15	27	100	UNIFORMES
1603	63	15	28	100	UNIFORMES
1604	63	15	29	100	UNIFORMES
1605	63	15	30	100	UNIFORMES
1606	63	15	31	100	UNIFORMES
1607	63	15	32	100	UNIFORMES
1608	63	15	33	100	UNIFORMES
1609	63	15	34	100	UNIFORMES
1610	63	15	35	99	UNIFORMES
1611	63	15	36	100	UNIFORMES
1612	63	15	37	100	UNIFORMES
1613	63	15	38	100	UNIFORMES
1614	63	15	39	100	UNIFORMES
1615	63	15	40	100	UNIFORMES
1616	63	15	41	100	UNIFORMES
1617	63	15	42	100	UNIFORMES
1618	63	15	43	100	UNIFORMES
1619	64	9	EGG	20	UNIFORMES
1620	64	9	GG	20	UNIFORMES
1621	64	9	G	20	UNIFORMES
1622	64	9	M	20	UNIFORMES
1623	64	9	P	20	UNIFORMES
1624	64	9	PP	20	UNIFORMES
1625	64	9	16	20	UNIFORMES
1626	64	9	14	20	UNIFORMES
1627	64	9	12	20	UNIFORMES
1628	64	9	10	20	UNIFORMES
1629	64	9	08	20	UNIFORMES
1630	64	9	06	20	UNIFORMES
1631	64	9	04	20	UNIFORMES
1632	64	9	02	20	UNIFORMES
1633	64	13	EGG	20	UNIFORMES
1634	64	13	GG	20	UNIFORMES
1635	64	13	G	20	UNIFORMES
1636	64	13	M	20	UNIFORMES
1637	64	13	P	20	UNIFORMES
1638	64	13	PP	20	UNIFORMES
1639	64	13	16	20	UNIFORMES
1640	64	13	14	20	UNIFORMES
1641	64	13	12	20	UNIFORMES
1642	64	13	10	20	UNIFORMES
1643	64	13	08	20	UNIFORMES
1644	64	13	06	20	UNIFORMES
1645	64	13	04	20	UNIFORMES
1646	64	13	02	20	UNIFORMES
1647	64	7	12	20	UNIFORMES
1648	64	7	10	20	UNIFORMES
1649	64	7	08	20	UNIFORMES
1650	64	7	06	20	UNIFORMES
1651	64	7	04	20	UNIFORMES
1652	64	7	02	20	UNIFORMES
1653	64	7	EGG	20	UNIFORMES
1654	64	7	GG	20	UNIFORMES
1655	64	7	G	20	UNIFORMES
1656	64	7	M	20	UNIFORMES
1657	64	7	P	20	UNIFORMES
1658	64	7	PP	20	UNIFORMES
1659	64	7	16	20	UNIFORMES
1660	64	7	14	20	UNIFORMES
1661	64	11	EGG	20	UNIFORMES
1662	64	11	GG	20	UNIFORMES
1663	64	11	G	20	UNIFORMES
1664	64	11	M	20	UNIFORMES
1665	64	11	P	20	UNIFORMES
1666	64	11	PP	20	UNIFORMES
1667	64	11	16	20	UNIFORMES
1668	64	11	14	20	UNIFORMES
1669	64	11	12	20	UNIFORMES
1670	64	11	10	20	UNIFORMES
1671	64	11	08	20	UNIFORMES
1672	64	11	06	20	UNIFORMES
1673	64	11	04	20	UNIFORMES
1674	64	11	02	20	UNIFORMES
1675	64	12	EGG	20	UNIFORMES
1676	64	12	GG	20	UNIFORMES
1677	64	12	G	20	UNIFORMES
1678	64	12	M	20	UNIFORMES
1679	64	12	P	20	UNIFORMES
1680	64	12	PP	20	UNIFORMES
1681	64	12	16	20	UNIFORMES
1682	64	12	14	20	UNIFORMES
1683	64	12	12	20	UNIFORMES
1684	64	12	10	20	UNIFORMES
1685	64	12	08	20	UNIFORMES
1686	64	12	06	20	UNIFORMES
1687	64	12	04	20	UNIFORMES
1688	64	12	02	20	UNIFORMES
1689	64	8	EGG	20	UNIFORMES
1690	64	8	GG	20	UNIFORMES
1691	64	8	G	20	UNIFORMES
1692	64	8	M	20	UNIFORMES
1693	64	8	P	20	UNIFORMES
1694	64	8	PP	20	UNIFORMES
1695	64	8	16	20	UNIFORMES
1696	64	8	14	20	UNIFORMES
1697	64	8	12	20	UNIFORMES
1698	64	8	10	20	UNIFORMES
1699	64	8	08	20	UNIFORMES
1700	64	8	06	20	UNIFORMES
1701	64	8	04	20	UNIFORMES
1702	64	8	02	20	UNIFORMES
1703	64	10	EGG	20	UNIFORMES
1704	64	10	GG	20	UNIFORMES
1705	64	10	G	20	UNIFORMES
1706	64	10	M	20	UNIFORMES
1707	64	10	P	20	UNIFORMES
1708	64	10	PP	20	UNIFORMES
1709	64	10	16	20	UNIFORMES
1710	64	10	14	20	UNIFORMES
1711	64	10	12	20	UNIFORMES
1712	64	10	10	20	UNIFORMES
1713	64	10	08	20	UNIFORMES
1714	64	10	06	20	UNIFORMES
1715	64	10	04	20	UNIFORMES
1716	64	10	02	20	UNIFORMES
1717	64	14	EGG	20	UNIFORMES
1718	64	14	GG	20	UNIFORMES
1719	64	14	G	20	UNIFORMES
1720	64	14	M	20	UNIFORMES
1721	64	14	P	20	UNIFORMES
1722	64	14	PP	20	UNIFORMES
1723	64	14	16	20	UNIFORMES
1724	64	14	14	20	UNIFORMES
1725	64	14	12	20	UNIFORMES
1726	64	14	10	20	UNIFORMES
1727	64	14	08	20	UNIFORMES
1728	64	14	06	20	UNIFORMES
1729	64	14	04	20	UNIFORMES
1730	64	14	02	20	UNIFORMES
1731	64	15	43	20	UNIFORMES
1732	64	15	42	20	UNIFORMES
1733	64	15	41	20	UNIFORMES
1734	64	15	40	20	UNIFORMES
1735	64	15	39	20	UNIFORMES
1736	64	15	38	20	UNIFORMES
1737	64	15	37	20	UNIFORMES
1738	64	15	36	20	UNIFORMES
1739	64	15	35	20	UNIFORMES
1740	64	15	34	20	UNIFORMES
1741	64	15	33	20	UNIFORMES
1742	64	15	32	20	UNIFORMES
1743	64	15	31	20	UNIFORMES
1744	64	15	30	20	UNIFORMES
1745	64	15	29	20	UNIFORMES
1746	64	15	28	20	UNIFORMES
1747	64	15	27	20	UNIFORMES
1748	64	15	26	20	UNIFORMES
1749	64	15	25	20	UNIFORMES
1750	64	15	24	20	UNIFORMES
1751	64	15	23	20	UNIFORMES
1752	64	15	22	20	UNIFORMES
1753	65	1	N/A	10	MATERIAL
1754	65	2	N/A	10	MATERIAL
1755	65	3	N/A	10	MATERIAL
1756	65	4	N/A	10	MATERIAL
1757	65	5	N/A	10	MATERIAL
1758	66	7	10	1	UNIFORMES
1759	66	7	12	1	UNIFORMES
1760	66	7	14	1	UNIFORMES
1761	66	7	16	1	UNIFORMES
1762	66	7	02	1	UNIFORMES
1763	66	7	04	1	UNIFORMES
1764	66	7	06	1	UNIFORMES
1765	66	7	08	1	UNIFORMES
1766	66	7	PP	1	UNIFORMES
1767	66	7	P	1	UNIFORMES
1768	66	7	M	1	UNIFORMES
1769	66	7	G	1	UNIFORMES
1770	66	7	GG	1	UNIFORMES
1771	66	7	EGG	1	UNIFORMES
1772	66	8	10	1	UNIFORMES
1773	66	8	12	1	UNIFORMES
1774	66	8	14	1	UNIFORMES
1775	66	8	16	1	UNIFORMES
1776	66	8	02	1	UNIFORMES
1777	66	8	04	1	UNIFORMES
1778	66	8	06	1	UNIFORMES
1779	66	8	08	1	UNIFORMES
1780	66	8	PP	1	UNIFORMES
1781	66	8	P	1	UNIFORMES
1782	66	8	M	1	UNIFORMES
1783	66	8	G	1	UNIFORMES
1784	66	8	GG	1	UNIFORMES
1785	66	8	EGG	1	UNIFORMES
1786	66	9	10	1	UNIFORMES
1787	66	9	12	1	UNIFORMES
1788	66	9	14	1	UNIFORMES
1789	66	9	16	1	UNIFORMES
1790	66	9	02	1	UNIFORMES
1791	66	9	04	1	UNIFORMES
1792	66	9	06	1	UNIFORMES
1793	66	9	08	1	UNIFORMES
1794	66	9	PP	1	UNIFORMES
1795	66	9	P	1	UNIFORMES
1796	66	9	M	1	UNIFORMES
1797	66	9	G	1	UNIFORMES
1798	66	9	GG	1	UNIFORMES
1799	66	9	EGG	1	UNIFORMES
1800	66	10	10	1	UNIFORMES
1801	66	10	12	1	UNIFORMES
1802	66	10	14	1	UNIFORMES
1803	66	10	16	1	UNIFORMES
1804	66	10	02	1	UNIFORMES
1805	66	10	04	1	UNIFORMES
1806	66	10	06	1	UNIFORMES
1807	66	10	08	1	UNIFORMES
1808	66	10	PP	1	UNIFORMES
1809	66	10	P	1	UNIFORMES
1810	66	10	M	1	UNIFORMES
1811	66	10	G	1	UNIFORMES
1812	66	10	GG	1	UNIFORMES
1813	66	10	EGG	1	UNIFORMES
1814	66	11	10	1	UNIFORMES
1815	66	11	12	1	UNIFORMES
1816	66	11	14	1	UNIFORMES
1817	66	11	16	1	UNIFORMES
1818	66	11	02	1	UNIFORMES
1819	66	11	04	1	UNIFORMES
1820	66	11	06	1	UNIFORMES
1821	66	11	08	1	UNIFORMES
1822	66	11	PP	1	UNIFORMES
1823	66	11	P	1	UNIFORMES
1824	66	11	M	1	UNIFORMES
1825	66	11	G	1	UNIFORMES
1826	66	11	GG	1	UNIFORMES
1827	66	11	EGG	1	UNIFORMES
1828	66	12	10	1	UNIFORMES
1829	66	12	12	1	UNIFORMES
1830	66	12	14	1	UNIFORMES
1831	66	12	16	1	UNIFORMES
1832	66	12	02	1	UNIFORMES
1833	66	12	04	1	UNIFORMES
1834	66	12	06	1	UNIFORMES
1835	66	12	08	1	UNIFORMES
1836	66	12	PP	1	UNIFORMES
1837	66	12	P	1	UNIFORMES
1838	66	12	M	1	UNIFORMES
1839	66	12	G	1	UNIFORMES
1840	66	12	GG	1	UNIFORMES
1841	66	12	EGG	1	UNIFORMES
1842	66	13	10	1	UNIFORMES
1843	66	13	12	1	UNIFORMES
1844	66	13	14	1	UNIFORMES
1845	66	13	16	1	UNIFORMES
1846	66	13	02	1	UNIFORMES
1847	66	13	04	1	UNIFORMES
1848	66	13	06	1	UNIFORMES
1849	66	13	08	1	UNIFORMES
1850	66	13	PP	1	UNIFORMES
1851	66	13	P	1	UNIFORMES
1852	66	13	M	1	UNIFORMES
1853	66	13	G	1	UNIFORMES
1854	66	13	GG	1	UNIFORMES
1855	66	13	EGG	1	UNIFORMES
1856	66	14	10	1	UNIFORMES
1857	66	14	12	1	UNIFORMES
1858	66	14	14	1	UNIFORMES
1859	66	14	16	1	UNIFORMES
1860	66	14	02	1	UNIFORMES
1861	66	14	04	1	UNIFORMES
1862	66	14	06	1	UNIFORMES
1863	66	14	08	1	UNIFORMES
1864	66	14	PP	1	UNIFORMES
1865	66	14	P	1	UNIFORMES
1866	66	14	M	1	UNIFORMES
1867	66	14	G	1	UNIFORMES
1868	66	14	GG	1	UNIFORMES
1869	66	14	EGG	1	UNIFORMES
1870	66	15	22	1	UNIFORMES
1871	66	15	23	1	UNIFORMES
1872	66	15	24	1	UNIFORMES
1873	66	15	25	1	UNIFORMES
1874	66	15	26	1	UNIFORMES
1875	66	15	27	1	UNIFORMES
1876	66	15	28	1	UNIFORMES
1877	66	15	29	1	UNIFORMES
1878	66	15	30	1	UNIFORMES
1879	66	15	31	1	UNIFORMES
1880	66	15	32	1	UNIFORMES
1881	66	15	33	1	UNIFORMES
1882	66	15	34	1	UNIFORMES
1883	66	15	35	1	UNIFORMES
1884	66	15	36	1	UNIFORMES
1885	66	15	37	1	UNIFORMES
1886	66	15	38	1	UNIFORMES
1887	66	15	39	1	UNIFORMES
1888	66	15	40	1	UNIFORMES
1889	66	15	41	1	UNIFORMES
1890	66	15	42	1	UNIFORMES
1891	66	15	43	1	UNIFORMES
1892	67	7	10	1	UNIFORMES
1893	67	7	12	1	UNIFORMES
1894	67	7	14	1	UNIFORMES
1895	67	7	16	1	UNIFORMES
1896	67	7	02	1	UNIFORMES
1897	67	7	04	1	UNIFORMES
1898	67	7	06	1	UNIFORMES
1899	67	7	08	1	UNIFORMES
1900	67	7	PP	1	UNIFORMES
1901	67	7	P	1	UNIFORMES
1902	67	7	M	1	UNIFORMES
1903	67	7	G	1	UNIFORMES
1904	67	7	GG	1	UNIFORMES
1905	67	7	EGG	1	UNIFORMES
1906	67	13	10	1	UNIFORMES
1907	67	13	12	1	UNIFORMES
1908	67	13	14	1	UNIFORMES
1909	67	13	16	1	UNIFORMES
1910	67	13	02	1	UNIFORMES
1911	67	13	04	1	UNIFORMES
1912	67	13	06	1	UNIFORMES
1913	67	13	08	1	UNIFORMES
1914	67	13	PP	1	UNIFORMES
1915	67	13	P	1	UNIFORMES
1916	67	14	10	1	UNIFORMES
1917	67	14	12	1	UNIFORMES
1918	67	14	14	1	UNIFORMES
1919	67	14	16	1	UNIFORMES
1920	67	14	02	1	UNIFORMES
1921	67	14	04	1	UNIFORMES
1922	67	14	06	1	UNIFORMES
1923	67	14	08	1	UNIFORMES
1924	67	14	PP	1	UNIFORMES
1925	67	14	P	1	UNIFORMES
1926	67	14	M	1	UNIFORMES
1927	67	14	G	1	UNIFORMES
1928	67	14	GG	1	UNIFORMES
1929	67	14	EGG	1	UNIFORMES
1930	68	13	10	1	UNIFORMES
1931	68	13	12	1	UNIFORMES
1932	68	13	14	1	UNIFORMES
1933	68	13	16	1	UNIFORMES
1934	68	13	02	1	UNIFORMES
1935	68	13	04	1	UNIFORMES
1936	68	13	06	1	UNIFORMES
1937	68	13	08	1	UNIFORMES
1938	68	13	PP	1	UNIFORMES
1939	68	13	P	1	UNIFORMES
1940	68	13	M	1	UNIFORMES
1941	68	13	G	1	UNIFORMES
1942	68	13	GG	1	UNIFORMES
1943	68	13	EGG	1	UNIFORMES
1944	69	7	10	1	UNIFORMES
1945	69	7	12	1	UNIFORMES
1946	69	7	14	1	UNIFORMES
1947	69	7	16	1	UNIFORMES
1948	69	7	02	1	UNIFORMES
1949	69	7	04	1	UNIFORMES
1950	69	7	06	1	UNIFORMES
1951	69	7	08	1	UNIFORMES
1952	69	7	PP	1	UNIFORMES
1953	69	7	P	1	UNIFORMES
1954	69	7	M	1	UNIFORMES
1955	69	7	G	1	UNIFORMES
1956	69	7	GG	1	UNIFORMES
1957	69	7	EGG	1	UNIFORMES
1958	70	13	02	1	UNIFORMES
1959	70	13	04	1	UNIFORMES
1960	70	13	06	1	UNIFORMES
1961	70	13	08	1	UNIFORMES
1962	70	13	10	1	UNIFORMES
1963	70	13	12	1	UNIFORMES
1964	70	13	14	1	UNIFORMES
1965	70	13	16	1	UNIFORMES
1966	70	13	PP	1	UNIFORMES
1967	70	13	P	1	UNIFORMES
1968	70	13	M	1	UNIFORMES
1969	70	13	G	1	UNIFORMES
1970	70	13	GG	1	UNIFORMES
1971	70	13	EGG	1	UNIFORMES
1972	71	13	02	10	UNIFORMES
1973	71	13	04	9	UNIFORMES
1974	72	13	02	2	UNIFORMES
1975	73	13	02	4	UNIFORMES
1976	74	13	02	10	UNIFORMES
1977	74	13	04	10	UNIFORMES
1978	74	13	06	10	UNIFORMES
1979	74	13	08	10	UNIFORMES
1980	74	13	10	10	UNIFORMES
1981	74	13	12	10	UNIFORMES
1982	74	13	14	10	UNIFORMES
1983	74	13	16	10	UNIFORMES
1984	74	13	PP	10	UNIFORMES
1985	74	13	P	10	UNIFORMES
1986	74	13	M	10	UNIFORMES
1987	74	13	G	10	UNIFORMES
1988	74	13	GG	10	UNIFORMES
1989	74	13	EGG	10	UNIFORMES
1990	74	14	02	10	UNIFORMES
1991	74	14	04	10	UNIFORMES
1992	74	7	02	10	UNIFORMES
1993	74	7	04	10	UNIFORMES
1994	74	11	02	10	UNIFORMES
1995	74	11	04	10	UNIFORMES
1996	74	12	02	10	UNIFORMES
1997	74	12	04	10	UNIFORMES
1998	74	8	02	10	UNIFORMES
1999	74	8	04	10	UNIFORMES
2000	74	10	02	10	UNIFORMES
2001	74	10	04	10	UNIFORMES
2002	74	9	02	10	UNIFORMES
2003	74	9	04	10	UNIFORMES
2004	74	15	22	10	UNIFORMES
2005	74	15	23	10	UNIFORMES
2006	75	13	02	10	UNIFORMES
2007	76	1	N/A	5	MATERIAL
2008	76	2	N/A	5	MATERIAL
2009	76	3	N/A	5	MATERIAL
2010	76	4	N/A	5	MATERIAL
2011	76	5	N/A	5	MATERIAL
2012	76	13	02	5	UNIFORMES
2013	76	14	02	5	UNIFORMES
2014	77	3	N/A	32	MATERIAL
2015	77	7	04	35	UNIFORMES
2016	77	8	04	35	UNIFORMES
2017	77	9	04	35	UNIFORMES
2018	77	10	04	35	UNIFORMES
2019	77	11	04	35	UNIFORMES
2020	77	12	04	35	UNIFORMES
2021	77	13	04	35	UNIFORMES
2022	77	14	04	35	UNIFORMES
2023	77	15	23	35	UNIFORMES
\.


--
-- Data for Name: historico_log_pedidos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.historico_log_pedidos (id, data, pedido_id, usuario_id, status_anterior, status_novo, volumes, observacao) FROM stdin;
\.


--
-- Data for Name: historico_movimentacoes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.historico_movimentacoes (id, data, usuario_id, produto_id, quantidade, tipo_movimentacao, origem_destino) FROM stdin;
\.


--
-- Data for Name: impressoras; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.impressoras (id, local_id, modelo, data_cadastro) FROM stdin;
1	1	color	2026-02-02 23:50:06.14631
2	2	color	2026-02-02 23:54:24.276716
3	4	color	2026-02-02 23:54:46.588157
5	5	mono	2026-02-02 23:58:16.259061
6	6	mono	2026-02-02 23:58:31.013381
7	7	mono	2026-02-02 23:58:44.714181
8	8	mono	2026-02-02 23:59:49.288524
9	9	color	2026-02-03 00:00:37.068239
10	14	mono	2026-02-03 00:09:31.299726
11	10	color	2026-02-03 08:11:58.02839
12	11	mono	2026-02-03 08:12:18.620183
13	11	color	2026-02-03 08:12:35.335519
14	13	mono	2026-02-03 08:12:49.572012
15	15	mono	2026-02-03 08:13:06.310578
16	16	color	2026-02-03 08:13:17.668072
17	18	mono	2026-02-03 08:13:30.111227
18	17	mono	2026-02-03 08:13:42.66396
19	19	mono	2026-02-03 08:13:51.390736
20	20	mono	2026-02-03 08:14:04.878759
21	21	mono	2026-02-03 08:14:13.376693
23	22	color	2026-02-03 08:14:33.631148
24	24	mono	2026-02-03 08:14:53.837365
25	24	color	2026-02-03 08:15:01.519381
26	25	mono	2026-02-03 08:15:12.534308
27	26	mono	2026-02-03 08:15:42.912653
28	30	mono	2026-02-03 08:16:07.225043
29	27	mono	2026-02-03 08:16:16.678984
30	28	mono	2026-02-03 08:16:43.72117
31	29	mono	2026-02-03 08:16:54.135596
32	31	color	2026-02-03 08:17:04.67862
33	34	mono	2026-02-03 08:17:15.096599
34	35	color	2026-02-03 08:17:25.439946
35	33	color	2026-02-03 08:17:40.927232
36	32	color	2026-02-03 08:17:52.043747
37	39	mono	2026-02-03 15:30:08.73974
38	40	mono	2026-02-03 15:30:25.292504
39	14	color	2026-02-12 15:13:28.086723
40	14	color	2026-02-12 15:16:48.290079
41	14	color	2026-02-12 15:16:58.896336
42	44	color	2026-02-24 10:21:56.966906
43	41	color	2026-02-24 10:22:12.133445
44	46	color	2026-02-24 10:22:57.598868
45	45	mono	2026-02-24 11:52:14.811317
46	40	color	2026-02-26 08:37:55.028732
47	3	color	2026-02-26 08:56:06.983307
48	12	duplicadora	2026-02-27 08:45:48.563992
49	16	duplicadora	2026-02-27 08:46:11.780774
50	19	duplicadora	2026-02-27 08:46:24.913497
51	21	duplicadora	2026-02-27 08:46:43.795004
52	28	duplicadora	2026-02-27 08:47:03.586979
53	29	duplicadora	2026-02-27 08:47:18.572623
54	47	duplicadora	2026-03-09 08:44:33.841354
55	47	duplicadora	2026-04-09 09:48:58.155414
56	23	mono	2026-06-08 09:59:26.971677
57	22	duplicadora	2026-06-09 12:01:13.702154
60	53	oki	2026-09-25 14:57:41.074273
61	52	oki	2026-09-25 14:57:51.400608
62	12	mono	2026-12-04 08:13:37.034648
4	47	color	2026-02-02 23:55:27.050319
63	48	mono	2026-12-11 14:52:00.001689
64	56	mono	2026-12-11 14:52:16.633301
65	36	mono	2026-12-11 14:52:30.47139
66	58	mono	2026-12-11 14:52:55.732369
67	58	color	2026-12-11 14:53:06.786578
68	54	color	2026-12-11 14:53:22.868141
69	38	mono	2026-12-11 14:53:39.019403
70	42	mono	2026-12-11 14:53:56.721682
71	43	mono	2026-12-11 14:54:09.012966
\.


--
-- Data for Name: ir_arquivos_split; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.ir_arquivos_split (id, cpf_hash, nome_arquivo, data_geracao) FROM stdin;
\.


--
-- Data for Name: ir_auditoria_acessos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.ir_auditoria_acessos (id, cpf_tentativa, ip_origem, data_hora, user_agent, resultado) FROM stdin;
\.


--
-- Data for Name: ir_colaboradores_dados; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.ir_colaboradores_dados (cpf, matricula) FROM stdin;
\.


--
-- Data for Name: itens_pedido; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.itens_pedido (id, pedido_id, produto_id, tamanho, quantidade) FROM stdin;
765	38	13	EGG	100
764	38	13	GG	100
763	38	13	G	100
762	38	13	M	100
761	38	13	P	100
760	38	13	PP	100
759	38	13	16	100
758	38	13	14	100
757	38	13	12	100
756	38	13	10	100
755	38	13	08	100
754	38	13	06	100
753	38	13	04	100
752	38	13	02	100
900	40	1	N/A	50
901	40	2	N/A	50
902	40	3	N/A	50
903	40	4	N/A	50
904	40	5	N/A	50
906	42	17	\N	1
1041	44	1	N/A	10
1042	44	2	N/A	10
1043	44	3	N/A	10
1044	44	4	N/A	10
1045	44	5	N/A	10
1125	45	12	P	1
1126	45	12	M	1
1127	45	12	G	1
1128	45	12	GG	1
1129	45	12	EGG	1
1130	45	13	10	1
1131	45	13	12	1
1132	45	13	14	1
1133	45	13	16	1
1134	45	13	02	1
1135	45	13	04	1
1136	45	13	06	1
1137	45	13	08	1
1138	45	13	PP	1
1139	45	13	P	1
1140	45	13	M	1
1141	45	13	G	1
1142	45	13	GG	1
1143	45	13	EGG	1
1144	45	14	10	1
1145	45	14	12	1
1146	45	14	14	1
1147	45	14	16	1
1148	45	14	02	1
1149	45	14	04	1
1150	45	14	06	1
1151	45	14	08	1
1152	45	14	PP	1
1153	45	14	P	1
1154	45	14	M	1
1155	45	14	G	1
1156	45	14	GG	1
1157	45	14	EGG	1
1158	45	15	22	1
1159	45	15	23	1
1160	45	15	24	1
1161	45	15	25	1
1162	45	15	26	1
1163	45	15	27	1
1164	45	15	28	1
1165	45	15	29	1
1166	45	15	30	1
1167	45	15	31	1
1168	45	15	32	1
1169	45	15	33	1
1170	45	15	34	1
1171	45	15	35	1
1172	45	15	36	1
1173	45	15	37	1
1174	45	15	38	1
1175	45	15	39	1
1176	45	15	40	1
1177	45	15	41	1
1178	45	15	42	1
1179	45	15	43	1
1180	46	7	10	1
1181	46	7	12	1
1182	46	7	14	1
1183	46	7	16	1
1184	46	7	02	1
1185	46	7	04	1
1186	46	7	06	1
1187	46	7	08	1
1188	46	7	PP	1
1189	46	7	P	1
1190	46	7	M	1
1191	46	7	G	1
1192	46	7	GG	1
1193	46	7	EGG	1
1194	46	13	10	1
1195	46	13	12	1
1196	46	13	14	1
1197	46	13	16	1
1198	46	13	02	1
1199	46	13	04	1
1200	46	13	06	1
1201	46	13	08	1
1202	46	13	PP	1
1203	46	13	P	1
1204	46	14	10	1
1205	46	14	12	1
1018	43	9	EGG	20
1017	43	9	GG	20
1016	43	9	G	20
1015	43	9	M	20
1014	43	9	P	20
1013	43	9	PP	20
1012	43	9	16	20
1011	43	9	14	20
1010	43	9	12	20
1009	43	9	10	20
766	39	13	02	100
767	39	13	04	100
768	39	13	06	100
769	39	13	08	100
770	39	13	10	100
771	39	13	12	100
772	39	13	14	100
773	39	13	16	100
774	39	13	PP	100
775	39	13	P	100
776	39	13	M	100
777	39	13	G	100
778	39	13	GG	100
1008	43	9	08	20
1007	43	9	06	20
1006	43	9	04	20
1005	43	9	02	20
920	43	13	EGG	20
919	43	13	GG	20
918	43	13	G	20
917	43	13	M	20
916	43	13	P	20
915	43	13	PP	20
914	43	13	16	20
913	43	13	14	20
1206	46	14	14	1
1207	46	14	16	1
1208	46	14	02	1
1209	46	14	04	1
1210	46	14	06	1
1211	46	14	08	1
1212	46	14	PP	1
1213	46	14	P	1
1214	46	14	M	1
1215	46	14	G	1
1216	46	14	GG	1
1217	46	14	EGG	1
1218	47	13	10	1
779	39	13	EGG	100
780	39	14	02	100
781	39	14	04	100
782	39	14	06	100
783	39	14	08	100
784	39	14	10	100
785	39	14	12	100
786	39	14	14	100
787	39	14	16	100
788	39	14	PP	100
789	39	14	P	100
790	39	14	M	100
791	39	14	G	100
792	39	14	GG	100
793	39	14	EGG	100
794	39	7	02	100
795	39	7	04	100
796	39	7	06	100
797	39	7	08	100
798	39	7	10	100
799	39	7	12	100
800	39	7	14	100
801	39	7	16	100
802	39	7	PP	100
803	39	7	P	100
804	39	7	M	100
805	39	7	G	100
806	39	7	GG	100
807	39	7	EGG	100
808	39	11	02	100
809	39	11	04	100
810	39	11	06	100
811	39	11	08	100
812	39	11	10	100
813	39	11	12	100
814	39	11	14	100
815	39	11	16	100
816	39	11	PP	100
817	39	11	P	100
818	39	11	M	100
819	39	11	G	100
820	39	11	GG	100
821	39	11	EGG	100
822	39	12	02	100
823	39	12	04	100
824	39	12	06	100
825	39	12	08	100
826	39	12	10	100
827	39	12	12	100
828	39	12	14	100
829	39	12	16	100
830	39	12	PP	100
831	39	12	P	100
832	39	12	M	100
833	39	12	G	100
834	39	12	GG	100
835	39	12	EGG	100
836	39	8	02	100
837	39	8	04	100
838	39	8	06	100
839	39	8	08	100
840	39	8	10	100
841	39	8	12	100
842	39	8	14	100
843	39	8	16	100
844	39	8	PP	100
845	39	8	P	100
846	39	8	M	100
847	39	8	G	100
848	39	8	GG	100
849	39	8	EGG	100
850	39	10	02	100
851	39	10	04	100
852	39	10	06	100
853	39	10	08	100
854	39	10	10	100
855	39	10	12	100
856	39	10	14	100
857	39	10	16	100
858	39	10	PP	100
859	39	10	P	100
860	39	10	M	100
861	39	10	G	100
862	39	10	GG	100
863	39	10	EGG	100
864	39	9	02	100
865	39	9	04	100
866	39	9	06	100
867	39	9	08	100
868	39	9	10	100
869	39	9	12	100
870	39	9	14	100
871	39	9	16	100
872	39	9	PP	100
873	39	9	P	100
874	39	9	M	100
875	39	9	G	100
876	39	9	GG	100
877	39	9	EGG	100
878	39	15	22	100
879	39	15	23	100
880	39	15	24	100
881	39	15	25	100
882	39	15	26	100
883	39	15	27	100
884	39	15	28	100
885	39	15	29	100
886	39	15	30	100
887	39	15	31	100
888	39	15	32	100
889	39	15	33	100
890	39	15	34	100
891	39	15	35	100
892	39	15	36	100
893	39	15	37	100
894	39	15	38	100
895	39	15	39	100
896	39	15	40	100
897	39	15	41	100
898	39	15	42	100
899	39	15	43	100
905	41	1	N/A	10
1046	45	7	10	1
1047	45	7	12	1
1048	45	7	14	1
1049	45	7	16	1
1050	45	7	02	1
1051	45	7	04	1
1052	45	7	06	1
1053	45	7	08	1
1054	45	7	PP	1
1055	45	7	P	1
1056	45	7	M	1
1057	45	7	G	1
1058	45	7	GG	1
1059	45	7	EGG	1
1060	45	8	10	1
1061	45	8	12	1
1062	45	8	14	1
1063	45	8	16	1
1064	45	8	02	1
1065	45	8	04	1
1066	45	8	06	1
1067	45	8	08	1
1068	45	8	PP	1
1069	45	8	P	1
1070	45	8	M	1
1071	45	8	G	1
1072	45	8	GG	1
1073	45	8	EGG	1
1074	45	9	10	1
1075	45	9	12	1
1076	45	9	14	1
1077	45	9	16	1
1078	45	9	02	1
1079	45	9	04	1
912	43	13	12	20
911	43	13	10	20
910	43	13	08	20
909	43	13	06	20
908	43	13	04	20
907	43	13	02	20
940	43	7	12	20
939	43	7	10	20
938	43	7	08	20
937	43	7	06	20
936	43	7	04	20
935	43	7	02	20
948	43	7	EGG	20
947	43	7	GG	20
946	43	7	G	20
945	43	7	M	20
944	43	7	P	20
943	43	7	PP	20
942	43	7	16	20
941	43	7	14	20
962	43	11	EGG	20
961	43	11	GG	20
960	43	11	G	20
959	43	11	M	20
958	43	11	P	20
957	43	11	PP	20
956	43	11	16	20
955	43	11	14	20
954	43	11	12	20
953	43	11	10	20
952	43	11	08	20
951	43	11	06	20
950	43	11	04	20
949	43	11	02	20
976	43	12	EGG	20
975	43	12	GG	20
974	43	12	G	20
973	43	12	M	20
972	43	12	P	20
971	43	12	PP	20
970	43	12	16	20
969	43	12	14	20
968	43	12	12	20
967	43	12	10	20
966	43	12	08	20
965	43	12	06	20
964	43	12	04	20
963	43	12	02	20
990	43	8	EGG	20
989	43	8	GG	20
988	43	8	G	20
987	43	8	M	20
986	43	8	P	20
985	43	8	PP	20
984	43	8	16	20
983	43	8	14	20
982	43	8	12	20
981	43	8	10	20
980	43	8	08	20
979	43	8	06	20
978	43	8	04	20
977	43	8	02	20
1004	43	10	EGG	20
1003	43	10	GG	20
1002	43	10	G	20
1001	43	10	M	20
1000	43	10	P	20
999	43	10	PP	20
998	43	10	16	20
997	43	10	14	20
996	43	10	12	20
995	43	10	10	20
994	43	10	08	20
993	43	10	06	20
992	43	10	04	20
991	43	10	02	20
934	43	14	EGG	20
933	43	14	GG	20
932	43	14	G	20
931	43	14	M	20
930	43	14	P	20
929	43	14	PP	20
928	43	14	16	20
927	43	14	14	20
926	43	14	12	20
925	43	14	10	20
924	43	14	08	20
923	43	14	06	20
922	43	14	04	20
921	43	14	02	20
1040	43	15	43	20
1039	43	15	42	20
1038	43	15	41	20
1037	43	15	40	20
1036	43	15	39	20
1035	43	15	38	20
1034	43	15	37	20
1033	43	15	36	20
1032	43	15	35	20
1031	43	15	34	20
1030	43	15	33	20
1029	43	15	32	20
1028	43	15	31	20
1027	43	15	30	20
1026	43	15	29	20
1025	43	15	28	20
1024	43	15	27	20
1023	43	15	26	20
1022	43	15	25	20
1021	43	15	24	20
1020	43	15	23	20
1019	43	15	22	20
1080	45	9	06	1
1081	45	9	08	1
1082	45	9	PP	1
1083	45	9	P	1
1084	45	9	M	1
1085	45	9	G	1
1086	45	9	GG	1
1087	45	9	EGG	1
1088	45	10	10	1
1089	45	10	12	1
1090	45	10	14	1
1091	45	10	16	1
1092	45	10	02	1
1093	45	10	04	1
1094	45	10	06	1
1095	45	10	08	1
1096	45	10	PP	1
1097	45	10	P	1
1098	45	10	M	1
1099	45	10	G	1
1100	45	10	GG	1
1101	45	10	EGG	1
1102	45	11	10	1
1103	45	11	12	1
1104	45	11	14	1
1105	45	11	16	1
1106	45	11	02	1
1107	45	11	04	1
1108	45	11	06	1
1109	45	11	08	1
1110	45	11	PP	1
1111	45	11	P	1
1112	45	11	M	1
1113	45	11	G	1
1114	45	11	GG	1
1115	45	11	EGG	1
1116	45	12	10	1
1117	45	12	12	1
1118	45	12	14	1
1119	45	12	16	1
1120	45	12	02	1
1121	45	12	04	1
1122	45	12	06	1
1123	45	12	08	1
1124	45	12	PP	1
1219	47	13	12	1
1220	47	13	14	1
1221	47	13	16	1
1222	47	13	02	1
1223	47	13	04	1
1224	47	13	06	1
1225	47	13	08	1
1226	47	13	PP	1
1227	47	13	P	1
1228	47	13	M	1
1229	47	13	G	1
1230	47	13	GG	1
1231	47	13	EGG	1
1246	49	17	\N	2
1314	59	14	08	1
1315	59	14	12	3
1316	59	14	14	1
1317	59	14	P	1
1249	51	7	10	1
1250	51	7	12	1
1251	51	7	14	1
1252	51	7	16	1
1253	51	7	02	1
1254	51	7	04	1
1255	51	7	06	1
1256	51	7	08	1
1257	51	7	PP	1
1258	51	7	P	1
1259	51	7	M	1
1260	51	7	G	1
1261	51	7	GG	1
1262	51	7	EGG	1
1232	48	13	02	1
1233	48	13	04	1
1234	48	13	06	1
1235	48	13	08	1
1236	48	13	10	1
1237	48	13	12	1
1238	48	13	14	1
1239	48	13	16	1
1240	48	13	PP	1
1241	48	13	P	1
1242	48	13	M	1
1243	48	13	G	1
1244	48	13	GG	1
1245	48	13	EGG	1
1247	50	13	02	10
1248	50	13	04	9
1318	59	7	08	1
1263	52	13	02	2
1319	59	7	12	3
1264	53	13	02	4
1265	54	13	02	10
1266	54	13	04	10
1267	54	13	06	10
1268	54	13	08	10
1269	54	13	10	10
1270	54	13	12	10
1271	54	13	14	10
1272	54	13	16	10
1273	54	13	PP	10
1274	54	13	P	10
1275	54	13	M	10
1276	54	13	G	10
1277	54	13	GG	10
1278	54	13	EGG	10
1279	54	14	02	10
1280	54	14	04	10
1281	54	7	02	10
1282	54	7	04	10
1283	54	11	02	10
1284	54	11	04	10
1285	54	12	02	10
1286	54	12	04	10
1287	54	8	02	10
1288	54	8	04	10
1289	54	10	02	10
1290	54	10	04	10
1291	54	9	02	10
1292	54	9	04	10
1293	54	15	22	10
1294	54	15	23	10
1295	55	13	02	10
1296	56	17	\N	1
1297	57	1	N/A	5
1298	57	2	N/A	5
1299	57	3	N/A	5
1300	57	4	N/A	5
1301	57	5	N/A	5
1302	57	13	02	5
1303	57	14	02	5
1304	58	3	N/A	32
1305	58	7	04	35
1306	58	8	04	35
1307	58	9	04	35
1308	58	10	04	35
1309	58	11	04	35
1310	58	12	04	35
1311	58	13	04	35
1312	58	14	04	35
1313	58	15	23	35
1320	59	7	14	1
1321	59	7	P	1
1322	59	11	08	1
1323	59	11	12	3
1324	59	11	14	1
1325	59	11	P	1
1326	60	7	08	1
1327	60	7	12	3
1328	60	7	14	1
1329	60	7	P	1
1330	60	10	08	1
1331	60	10	12	3
1332	60	10	14	1
1333	60	10	P	1
1334	61	7	G	10
1335	61	7	GG	5
1336	61	7	EGG	5
\.


--
-- Data for Name: locais; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.locais (id, nome, nome_oficial, status) FROM stdin;
1	CRECHE CLOTILDES	\N	ATIVO
2	CRECHE IRACEMA	\N	ATIVO
3	CRECHE VANDA GONCALVES	\N	ATIVO
4	CRECHE GIL DO GLORIA	\N	ATIVO
5	ALLAN KARDEC	\N	ATIVO
6	CARLOS PEREIRA NETO	\N	ATIVO
7	CLEDON CAVALCANTE	\N	ATIVO
8	DR FRANCISCO M. BRANDAO	\N	ATIVO
9	ELOI TEIXEIRA	\N	ATIVO
10	JOSE ANASTACIO	\N	ATIVO
11	JOSE BITTENCOURT	\N	ATIVO
12	JOSE DE ANCHIETA	\N	ATIVO
13	LUIZ DE CAMOES	\N	ATIVO
14	METODISTA	\N	ATIVO
15	MONTEIRO LOBATO	\N	ATIVO
16	OSCAR WEINSCHENCK	\N	ATIVO
17	PAULO FREIRE	\N	ATIVO
18	PASTOR ARSENIO	\N	ATIVO
19	ALBERTO PIRRO	\N	ATIVO
20	PROF GILVANEI PEREIRA	\N	ATIVO
21	JOAQUIM DE FREITAS	\N	ATIVO
22	LEOPOLDO MACHADO	\N	ATIVO
23	PROF SEBASTIAO VERISSIMO	\N	ATIVO
24	UBIRAJARA FERREIRA	\N	ATIVO
25	WASHINGTON MANOEL	\N	ATIVO
26	ANNA PEROBELLI	\N	ATIVO
27	DIVA TEIXEIRA	\N	ATIVO
28	MARIA C. P. XANCHAO	\N	ATIVO
29	SCINTILLA EXEL	\N	ATIVO
30	PROF VALCIRA SANTANA	\N	ATIVO
31	SANTO EXPEDITO	\N	ATIVO
32	SAO JOSE	\N	ATIVO
33	NELSON CARNEIRO	\N	ATIVO
34	TIRADENTES	\N	ATIVO
35	WALDICK PEREIRA	\N	ATIVO
36	SEMED - ADMINISTRACAO	\N	ATIVO
38	SEMED - INFRA	\N	ATIVO
39	CAEEQ	\N	ATIVO
40	CEADQ	\N	ATIVO
41	SEMED - DE	\N	ATIVO
42	SEMED - MATRICULA	\N	ATIVO
43	SEMED - CONSELHOS	\N	ATIVO
44	SEMED - RH	\N	ATIVO
45	SEMED - FINANCEIRO	\N	ATIVO
46	SEMED - TRANSPORTE	\N	ATIVO
47	SEMED - TI	\N	ATIVO
48	SEMED - COMPRAS	\N	ATIVO
50	TRANSFERÊNCIA	\N	ATIVO
51	PEDIDO EM TRANSPORTE	\N	ATIVO
52	PROF VERA MENEZES	\N	ATIVO
53	CRECHE ANA CLAUDIA	Creche Municipal Ana Claudia	ATIVO
54	SEMED - GABINETE	\N	ATIVO
55	SEMED - PROTOCOLO	\N	ATIVO
56	SEMED - NUTRICAO	\N	ATIVO
57	SEMED - SUPERVISAO	\N	ATIVO
58	SEMED - ASSESSORIA JURIDICA	\N	ATIVO
59	SEMED - CONTROLADORIA	\N	ATIVO
60	SEMED - LICITACAO	\N	ATIVO
61	SEDE DA SEMED	\N	ATIVO
37	GALPAO PRINCIPAL	\N	ATIVO
\.


--
-- Data for Name: log_status_pedidos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.log_status_pedidos (id, pedido_id, usuario_id, status_anterior, status_novo, data_hora, observacao) FROM stdin;
114	38	6	AGUARDANDO_AUTORIZACAO	APROVADO	2026-05-04 14:28:42.185377	Saída confirmada pelo Almoxarifado Central com baixa automática.
115	38	8	APROVADO	SEPARACAO_INICIADA	2026-05-04 14:28:50.05147	Usuário iniciou a conferência dos itens
116	38	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-04 14:28:52.894298	Remessa #43 registrada com 1400 unidades no total.
117	38	90	COLETA_LIBERADA	RECEBIDO	2026-05-04 14:29:20.598077	Recebimento confirmado na unidade. Tipo: SOLICITACAO
118	39	6	AGUARDANDO_AUTORIZACAO	APROVADO	2026-05-04 15:04:48.883643	Saída confirmada pelo Almoxarifado Central com baixa automática.
119	39	8	APROVADO	SEPARACAO_INICIADA	2026-05-04 15:04:57.41633	Usuário iniciou a conferência dos itens
120	39	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-04 15:05:03.899905	Remessa #44 registrada com 13400 unidades no total.
121	39	38	EM_TRANSPORTE	RECEBIDO	2026-05-04 15:07:39.356681	Recebimento confirmado na unidade. Tipo: SOLICITACAO
122	40	8	APROVADO	SEPARACAO_INICIADA	2026-05-04 15:33:32.419498	Usuário iniciou a conferência dos itens
123	40	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-04 15:34:57.365914	Remessa #45 registrada com 250 unidades no total.
124	41	8	APROVADO	SEPARACAO_INICIADA	2026-05-04 15:34:59.982198	Usuário iniciou a conferência dos itens
125	41	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-04 15:35:02.051488	Remessa #46 registrada com 10 unidades no total.
126	40	38	EM_TRANSPORTE	RECEBIDO	2026-05-04 15:54:28.425265	Recebimento confirmado na unidade. Tipo: SAIDA_DIRETA
127	41	90	EM_TRANSPORTE	RECEBIDO	2026-05-04 15:55:40.84982	Recebimento confirmado na unidade. Tipo: SAIDA_DIRETA
128	42	8	\N	COLETA_LIBERADA	2026-05-04 16:03:55.239668	Saída autorizada. Bens movidos para Trânsito (51)
129	42	90	COLETA_LIBERADA	RECEBIDO	2026-05-04 16:05:11.170382	Recebimento confirmado na unidade. Tipo: INFRA_PATRIMONIO
130	43	6	AGUARDANDO_AUTORIZACAO	APROVADO	2026-05-05 14:10:09.01087	Saída confirmada pelo Almoxarifado Central com baixa automática.
131	43	8	APROVADO	SEPARACAO_INICIADA	2026-05-05 14:10:54.386711	Usuário iniciou a conferência dos itens
132	43	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-05 14:12:32.285778	Remessa #48 registrada com 2680 unidades no total.
133	43	90	EM_TRANSPORTE	RECEBIDO	2026-05-05 14:13:36.843703	Recebimento confirmado na unidade. Tipo: SOLICITACAO
134	44	8	APROVADO	SEPARACAO_INICIADA	2026-05-05 14:32:58.816888	Usuário iniciou a conferência dos itens
135	44	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-05 14:33:04.001165	Remessa #49 registrada com 50 unidades no total.
136	44	90	EM_TRANSPORTE	RECEBIDO	2026-05-05 14:34:03.056365	Recebimento confirmado na unidade. Tipo: SAIDA_DIRETA
137	45	8	APROVADO	SEPARACAO_INICIADA	2026-05-05 14:52:55.914619	Usuário iniciou a conferência dos itens
138	45	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-05 14:53:29.513656	Remessa #50 registrada com 134 unidades no total.
139	45	90	COLETA_LIBERADA	RECEBIDO	2026-05-05 14:54:20.307245	Recebimento confirmado na unidade. Tipo: SAIDA_DIRETA
140	46	8	APROVADO	SEPARACAO_INICIADA	2026-05-05 14:58:11.886935	Usuário iniciou a conferência dos itens
141	46	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-05 14:58:17.218353	Remessa #51 registrada com 38 unidades no total.
142	46	90	EM_TRANSPORTE	RECEBIDO	2026-05-05 14:59:17.378929	Recebimento confirmado na unidade. Tipo: SAIDA_DIRETA
143	47	8	APROVADO	SEPARACAO_INICIADA	2026-05-05 15:01:48.160299	Usuário iniciou a conferência dos itens
144	47	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-05 15:01:51.186138	Remessa #52 registrada com 14 unidades no total.
145	47	90	EM_TRANSPORTE	RECEBIDO	2026-05-05 15:02:14.792783	Recebimento confirmado na unidade. Tipo: SAIDA_DIRETA
146	49	8	\N	COLETA_LIBERADA	2026-05-05 16:05:40.486511	Saída autorizada. Bens movidos para Trânsito (51)
147	49	90	COLETA_LIBERADA	RECEBIDO	2026-05-05 16:06:03.96059	Recebimento confirmado na unidade. Tipo: INFRA_PATRIMONIO
148	48	6	AGUARDANDO_AUTORIZACAO	APROVADO	2026-05-05 16:31:06.3712	Saída confirmada pelo Almoxarifado Central com baixa automática.
149	50	6	AGUARDANDO_AUTORIZACAO	APROVADO	2026-05-05 16:31:11.361164	Saída confirmada pelo Almoxarifado Central com baixa automática.
150	51	9	APROVADO	SEPARACAO_INICIADA	2026-05-05 16:31:42.457254	Usuário iniciou a conferência dos itens
151	51	9	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-05 16:31:55.70814	Remessa #54 registrada com 14 unidades no total.
152	51	38	EM_TRANSPORTE	RECEBIDO	2026-05-05 16:32:47.267096	Recebimento confirmado na unidade. Tipo: SAIDA_DIRETA
153	48	8	APROVADO	SEPARACAO_INICIADA	2026-05-05 17:24:56.519061	Usuário iniciou a conferência dos itens
154	48	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-05 17:24:59.568393	Remessa #55 registrada com 14 unidades no total.
155	50	8	APROVADO	SEPARACAO_INICIADA	2026-05-05 17:25:01.179941	Usuário iniciou a conferência dos itens
156	50	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-05 17:25:03.18306	Remessa #56 registrada com 19 unidades no total.
157	52	6	AGUARDANDO_AUTORIZACAO	APROVADO	2026-05-05 20:43:04.289014	Saída confirmada pelo Almoxarifado Central com baixa automática.
158	52	8	APROVADO	SEPARACAO_INICIADA	2026-05-05 20:44:15.73204	Usuário iniciou a conferência dos itens
159	52	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-05 20:44:28.755803	Remessa #57 registrada com 2 unidades no total.
160	53	6	AGUARDANDO_AUTORIZACAO	APROVADO	2026-05-05 21:26:26.532274	Saída confirmada pelo Almoxarifado Central com baixa automática.
161	53	8	APROVADO	SEPARACAO_INICIADA	2026-05-05 21:26:56.918474	Usuário iniciou a conferência dos itens
162	53	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-05 21:27:00.071073	Remessa #58 registrada com 4 unidades no total.
163	54	6	AGUARDANDO_AUTORIZACAO	APROVADO	2026-05-06 15:42:06.879208	Saída confirmada pelo Almoxarifado Central com baixa automática.
164	54	8	APROVADO	SEPARACAO_INICIADA	2026-05-06 15:42:14.954781	Usuário iniciou a conferência dos itens
165	54	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-06 15:42:18.807871	Remessa #59 registrada com 300 unidades no total.
166	54	41	EM_TRANSPORTE	RECEBIDO	2026-05-06 15:42:44.718791	Recebimento confirmado na unidade. Tipo: SOLICITACAO
167	55	6	AGUARDANDO_AUTORIZACAO	APROVADO	2026-05-06 15:45:25.167606	Saída confirmada pelo Almoxarifado Central com baixa automática.
168	55	8	APROVADO	SEPARACAO_INICIADA	2026-05-06 15:45:33.10665	Usuário iniciou a conferência dos itens
169	55	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-05-06 15:45:34.974411	Remessa #60 registrada com 10 unidades no total.
170	55	41	EM_TRANSPORTE	RECEBIDO	2026-05-06 15:46:08.277266	Recebimento confirmado na unidade. Tipo: SOLICITACAO
171	56	8	\N	COLETA_LIBERADA	2026-05-06 15:55:37.224502	Saída autorizada. Bens movidos para Trânsito (51)
172	56	90	COLETA_LIBERADA	RECEBIDO	2026-05-06 15:55:55.791462	Recebimento confirmado na unidade. Tipo: INFRA_PATRIMONIO
173	57	8	APROVADO	SEPARACAO_INICIADA	2026-06-26 16:04:29.362164	Usuário iniciou a conferência dos itens
174	57	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-06-26 16:04:34.524575	Remessa #62 registrada com 35 unidades no total.
175	57	65	EM_TRANSPORTE	RECEBIDO	2026-06-26 16:05:25.875356	Recebimento confirmado na unidade. Tipo: SAIDA_DIRETA
176	58	8	APROVADO	SEPARACAO_INICIADA	2026-06-30 11:32:52.037039	Usuário iniciou a conferência dos itens
177	58	8	SEPARACAO_INICIADA	COLETA_LIBERADA	2026-06-30 11:32:58.121028	Remessa #63 registrada com 347 unidades no total.
178	58	65	EM_TRANSPORTE	RECEBIDO	2026-06-30 11:33:29.119517	Recebimento confirmado na unidade. Tipo: SAIDA_DIRETA
\.


--
-- Data for Name: patrimonios; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.patrimonios (id, produto_id, numero_serie, local_id, setor_id, status, nota_fiscal, pedido_id, data_atualizacao, documento_id, estado, adquirido_pos_2025, url_nota_fiscal, em_transito, local_destino_id, patrimonio) FROM stdin;
\.


--
-- Data for Name: pedido_itens; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.pedido_itens (id, pedido_id, produto_id, quantidade_solicitada, quantidade_atendida, tamanho, patrimonio_id, quantidade_total_enviada, quantidade, quantidade_entregue_total, quantidade_enviada_agora, quantidade_enviada) FROM stdin;
\.


--
-- Data for Name: pedido_remessa_itens; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.pedido_remessa_itens (id, remessa_id, produto_id, tamanho, quantidade_enviada) FROM stdin;
473	43	13	02	100
474	43	13	04	100
475	43	13	06	100
476	43	13	08	100
477	43	13	10	100
478	43	13	12	100
479	43	13	14	100
480	43	13	16	100
481	43	13	PP	100
482	43	13	P	100
483	43	13	M	100
484	43	13	G	100
485	43	13	GG	100
486	43	13	EGG	100
487	44	13	02	100
488	44	13	04	100
489	44	13	06	100
490	44	13	08	100
491	44	13	10	100
492	44	13	12	100
493	44	13	14	100
494	44	13	16	100
495	44	13	PP	100
496	44	13	P	100
497	44	13	M	100
498	44	13	G	100
499	44	13	GG	100
500	44	13	EGG	100
501	44	14	02	100
502	44	14	04	100
503	44	14	06	100
504	44	14	08	100
505	44	14	10	100
506	44	14	12	100
507	44	14	14	100
508	44	14	16	100
509	44	14	PP	100
510	44	14	P	100
511	44	14	M	100
512	44	14	G	100
513	44	14	GG	100
514	44	14	EGG	100
515	44	7	02	100
516	44	7	04	100
517	44	7	06	100
518	44	7	08	100
519	44	7	10	100
520	44	7	12	100
521	44	7	14	100
522	44	7	16	100
523	44	7	PP	100
524	44	7	P	100
525	44	7	M	100
526	44	7	G	100
527	44	7	GG	100
528	44	7	EGG	100
529	44	11	02	100
530	44	11	04	100
531	44	11	06	100
532	44	11	08	100
533	44	11	10	100
534	44	11	12	100
535	44	11	14	100
536	44	11	16	100
537	44	11	PP	100
538	44	11	P	100
539	44	11	M	100
540	44	11	G	100
541	44	11	GG	100
542	44	11	EGG	100
543	44	12	02	100
544	44	12	04	100
545	44	12	06	100
546	44	12	08	100
547	44	12	10	100
548	44	12	12	100
549	44	12	14	100
550	44	12	16	100
551	44	12	PP	100
552	44	12	P	100
553	44	12	M	100
554	44	12	G	100
555	44	12	GG	100
556	44	12	EGG	100
557	44	8	02	100
558	44	8	04	100
559	44	8	06	100
560	44	8	08	100
561	44	8	10	100
562	44	8	12	100
563	44	8	14	100
564	44	8	16	100
565	44	8	PP	100
566	44	8	P	100
567	44	8	M	100
568	44	8	G	100
569	44	8	GG	100
570	44	8	EGG	100
571	44	10	02	100
572	44	10	04	100
573	44	10	06	100
574	44	10	08	100
575	44	10	10	100
576	44	10	12	100
577	44	10	14	100
578	44	10	16	100
579	44	10	PP	100
580	44	10	P	100
581	44	10	M	100
582	44	10	G	100
583	44	10	GG	100
584	44	10	EGG	100
585	44	9	02	100
586	44	9	04	100
587	44	9	06	100
588	44	9	08	100
589	44	9	10	100
590	44	9	12	100
591	44	9	14	100
592	44	9	16	100
593	44	9	PP	100
594	44	9	P	100
595	44	9	M	100
596	44	9	G	100
597	44	9	GG	100
598	44	9	EGG	100
599	44	15	22	100
600	44	15	23	100
601	44	15	24	100
602	44	15	25	100
603	44	15	26	100
604	44	15	27	100
605	44	15	28	100
606	44	15	29	100
607	44	15	30	100
608	44	15	31	100
609	44	15	32	100
610	44	15	33	100
611	44	15	34	100
612	44	15	35	100
613	44	15	36	100
614	44	15	37	100
615	44	15	38	100
616	44	15	39	100
617	44	15	40	100
618	44	15	41	100
619	44	15	42	100
620	44	15	43	100
621	45	1	N/A	50
622	45	2	N/A	50
623	45	3	N/A	50
624	45	4	N/A	50
625	45	5	N/A	50
626	46	1	N/A	10
627	48	9	EGG	20
628	48	9	GG	20
629	48	9	G	20
630	48	9	M	20
631	48	9	P	20
632	48	9	PP	20
633	48	9	16	20
634	48	9	14	20
635	48	9	12	20
636	48	9	10	20
637	48	9	08	20
638	48	9	06	20
639	48	9	04	20
640	48	9	02	20
641	48	13	EGG	20
642	48	13	GG	20
643	48	13	G	20
644	48	13	M	20
645	48	13	P	20
646	48	13	PP	20
647	48	13	16	20
648	48	13	14	20
649	48	13	12	20
650	48	13	10	20
651	48	13	08	20
652	48	13	06	20
653	48	13	04	20
654	48	13	02	20
655	48	7	12	20
656	48	7	10	20
657	48	7	08	20
658	48	7	06	20
659	48	7	04	20
660	48	7	02	20
661	48	7	EGG	20
662	48	7	GG	20
663	48	7	G	20
664	48	7	M	20
665	48	7	P	20
666	48	7	PP	20
667	48	7	16	20
668	48	7	14	20
669	48	11	EGG	20
670	48	11	GG	20
671	48	11	G	20
672	48	11	M	20
673	48	11	P	20
674	48	11	PP	20
675	48	11	16	20
676	48	11	14	20
677	48	11	12	20
678	48	11	10	20
679	48	11	08	20
680	48	11	06	20
681	48	11	04	20
682	48	11	02	20
683	48	12	EGG	20
684	48	12	GG	20
685	48	12	G	20
686	48	12	M	20
687	48	12	P	20
688	48	12	PP	20
689	48	12	16	20
690	48	12	14	20
691	48	12	12	20
692	48	12	10	20
693	48	12	08	20
694	48	12	06	20
695	48	12	04	20
696	48	12	02	20
697	48	8	EGG	20
698	48	8	GG	20
699	48	8	G	20
700	48	8	M	20
701	48	8	P	20
702	48	8	PP	20
703	48	8	16	20
704	48	8	14	20
705	48	8	12	20
706	48	8	10	20
707	48	8	08	20
708	48	8	06	20
709	48	8	04	20
710	48	8	02	20
711	48	10	EGG	20
712	48	10	GG	20
713	48	10	G	20
714	48	10	M	20
715	48	10	P	20
716	48	10	PP	20
717	48	10	16	20
718	48	10	14	20
719	48	10	12	20
720	48	10	10	20
721	48	10	08	20
722	48	10	06	20
723	48	10	04	20
724	48	10	02	20
725	48	14	EGG	20
726	48	14	GG	20
727	48	14	G	20
728	48	14	M	20
729	48	14	P	20
730	48	14	PP	20
731	48	14	16	20
732	48	14	14	20
733	48	14	12	20
734	48	14	10	20
735	48	14	08	20
736	48	14	06	20
737	48	14	04	20
738	48	14	02	20
739	48	15	43	20
740	48	15	42	20
741	48	15	41	20
742	48	15	40	20
743	48	15	39	20
744	48	15	38	20
745	48	15	37	20
746	48	15	36	20
747	48	15	35	20
748	48	15	34	20
749	48	15	33	20
750	48	15	32	20
751	48	15	31	20
752	48	15	30	20
753	48	15	29	20
754	48	15	28	20
755	48	15	27	20
756	48	15	26	20
757	48	15	25	20
758	48	15	24	20
759	48	15	23	20
760	48	15	22	20
761	49	1	N/A	10
762	49	2	N/A	10
763	49	3	N/A	10
764	49	4	N/A	10
765	49	5	N/A	10
766	50	9	EGG	1
767	50	9	GG	1
768	50	9	G	1
769	50	9	M	1
770	50	9	P	1
771	50	9	PP	1
772	50	9	08	1
773	50	9	06	1
774	50	9	04	1
775	50	9	02	1
776	50	9	16	1
777	50	9	14	1
778	50	9	12	1
779	50	9	10	1
780	50	13	EGG	1
781	50	13	GG	1
782	50	13	G	1
783	50	13	M	1
784	50	13	P	1
785	50	13	PP	1
786	50	13	08	1
787	50	13	06	1
788	50	13	04	1
789	50	13	02	1
790	50	13	16	1
791	50	13	14	1
792	50	13	12	1
793	50	13	10	1
794	50	7	EGG	1
795	50	7	GG	1
796	50	7	G	1
797	50	7	M	1
798	50	7	P	1
799	50	7	PP	1
800	50	7	08	1
801	50	7	06	1
802	50	7	04	1
803	50	7	02	1
804	50	7	16	1
805	50	7	14	1
806	50	7	12	1
807	50	7	10	1
808	50	11	EGG	1
809	50	11	GG	1
810	50	11	G	1
811	50	11	M	1
812	50	11	P	1
813	50	11	PP	1
814	50	11	08	1
815	50	11	06	1
816	50	11	04	1
817	50	11	02	1
818	50	11	16	1
819	50	11	14	1
820	50	11	12	1
821	50	11	10	1
822	50	12	PP	1
823	50	12	08	1
824	50	12	06	1
825	50	12	04	1
826	50	12	02	1
827	50	12	16	1
828	50	12	14	1
829	50	12	12	1
830	50	12	10	1
831	50	12	EGG	1
832	50	12	GG	1
833	50	12	G	1
834	50	12	M	1
835	50	12	P	1
836	50	8	EGG	1
837	50	8	GG	1
838	50	8	G	1
839	50	8	M	1
840	50	8	P	1
841	50	8	PP	1
842	50	8	08	1
843	50	8	06	1
844	50	8	04	1
845	50	8	02	1
846	50	8	16	1
847	50	8	14	1
848	50	8	12	1
849	50	8	10	1
850	50	10	EGG	1
851	50	10	GG	1
852	50	10	G	1
853	50	10	M	1
854	50	10	P	1
855	50	10	PP	1
856	50	10	08	1
857	50	10	06	1
858	50	10	04	1
859	50	10	02	1
860	50	10	16	1
861	50	10	14	1
862	50	10	12	1
863	50	10	10	1
864	50	14	EGG	1
865	50	14	GG	1
866	50	14	G	1
867	50	14	M	1
868	50	14	P	1
869	50	14	PP	1
870	50	14	08	1
871	50	14	06	1
872	50	14	04	1
873	50	14	02	1
874	50	14	16	1
875	50	14	14	1
876	50	14	12	1
877	50	14	10	1
878	50	15	43	1
879	50	15	42	1
880	50	15	41	1
881	50	15	40	1
882	50	15	39	1
883	50	15	38	1
884	50	15	37	1
885	50	15	36	1
886	50	15	35	1
887	50	15	34	1
888	50	15	33	1
889	50	15	32	1
890	50	15	31	1
891	50	15	30	1
892	50	15	29	1
893	50	15	28	1
894	50	15	27	1
895	50	15	26	1
896	50	15	25	1
897	50	15	24	1
898	50	15	23	1
899	50	15	22	1
900	51	13	P	1
901	51	13	PP	1
902	51	13	08	1
903	51	13	06	1
904	51	13	04	1
905	51	13	02	1
906	51	13	16	1
907	51	13	14	1
908	51	13	12	1
909	51	13	10	1
910	51	7	EGG	1
911	51	7	GG	1
912	51	7	G	1
913	51	7	M	1
914	51	7	P	1
915	51	7	PP	1
916	51	7	08	1
917	51	7	06	1
918	51	7	04	1
919	51	7	02	1
920	51	7	16	1
921	51	7	14	1
922	51	7	12	1
923	51	7	10	1
924	51	14	EGG	1
925	51	14	GG	1
926	51	14	G	1
927	51	14	M	1
928	51	14	P	1
929	51	14	PP	1
930	51	14	08	1
931	51	14	06	1
932	51	14	04	1
933	51	14	02	1
934	51	14	16	1
935	51	14	14	1
936	51	14	12	1
937	51	14	10	1
938	52	13	10	1
939	52	13	12	1
940	52	13	14	1
941	52	13	16	1
942	52	13	02	1
943	52	13	04	1
944	52	13	06	1
945	52	13	08	1
946	52	13	PP	1
947	52	13	P	1
948	52	13	M	1
949	52	13	G	1
950	52	13	GG	1
951	52	13	EGG	1
952	54	7	10	1
953	54	7	12	1
954	54	7	14	1
955	54	7	16	1
956	54	7	02	1
957	54	7	04	1
958	54	7	06	1
959	54	7	08	1
960	54	7	PP	1
961	54	7	P	1
962	54	7	M	1
963	54	7	G	1
964	54	7	GG	1
965	54	7	EGG	1
966	55	13	02	1
967	55	13	04	1
968	55	13	06	1
969	55	13	08	1
970	55	13	10	1
971	55	13	12	1
972	55	13	14	1
973	55	13	16	1
974	55	13	PP	1
975	55	13	P	1
976	55	13	M	1
977	55	13	G	1
978	55	13	GG	1
979	55	13	EGG	1
980	56	13	02	10
981	56	13	04	9
982	57	13	02	2
983	58	13	02	4
984	59	13	02	10
985	59	13	04	10
986	59	13	06	10
987	59	13	08	10
988	59	13	10	10
989	59	13	12	10
990	59	13	14	10
991	59	13	16	10
992	59	13	PP	10
993	59	13	P	10
994	59	13	M	10
995	59	13	G	10
996	59	13	GG	10
997	59	13	EGG	10
998	59	14	02	10
999	59	14	04	10
1000	59	7	02	10
1001	59	7	04	10
1002	59	11	02	10
1003	59	11	04	10
1004	59	12	02	10
1005	59	12	04	10
1006	59	8	02	10
1007	59	8	04	10
1008	59	10	02	10
1009	59	10	04	10
1010	59	9	02	10
1011	59	9	04	10
1012	59	15	22	10
1013	59	15	23	10
1014	60	13	02	10
1015	62	1	N/A	5
1016	62	2	N/A	5
1017	62	3	N/A	5
1018	62	4	N/A	5
1019	62	5	N/A	5
1020	62	13	02	5
1021	62	14	02	5
1022	63	3	N/A	32
1023	63	7	04	35
1024	63	8	04	35
1025	63	9	04	35
1026	63	10	04	35
1027	63	11	04	35
1028	63	12	04	35
1029	63	13	04	35
1030	63	14	04	35
1031	63	15	23	35
\.


--
-- Data for Name: pedido_remessas; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.pedido_remessas (id, pedido_id, data_criacao, status) FROM stdin;
60	55	2026-05-06 15:45:34.974411	RECEBIDO
61	56	2026-05-06 15:55:37.224502	RECEBIDO
55	48	2026-05-05 17:24:59.568393	EM_TRANSPORTE
58	53	2026-05-05 21:27:00.071073	EM_TRANSPORTE
62	57	2026-06-26 16:04:34.524575	RECEBIDO
63	58	2026-06-30 11:32:58.121028	RECEBIDO
43	38	2026-05-04 14:28:52.894298	RECEBIDO
44	39	2026-05-04 15:05:03.899905	RECEBIDO
45	40	2026-05-04 15:34:57.365914	RECEBIDO
46	41	2026-05-04 15:35:02.051488	RECEBIDO
47	42	2026-05-04 16:03:55.239668	RECEBIDO
48	43	2026-05-05 14:12:32.285778	RECEBIDO
49	44	2026-05-05 14:33:04.001165	RECEBIDO
50	45	2026-05-05 14:53:29.513656	RECEBIDO
51	46	2026-05-05 14:58:17.218353	RECEBIDO
52	47	2026-05-05 15:01:51.186138	RECEBIDO
53	49	2026-05-05 16:05:40.486511	RECEBIDO
54	51	2026-05-05 16:31:55.70814	RECEBIDO
56	50	2026-05-05 17:25:03.18306	PRONTO
57	52	2026-05-05 20:44:28.755803	PRONTO
59	54	2026-05-06 15:42:18.807871	RECEBIDO
\.


--
-- Data for Name: pedidos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.pedidos (id, usuario_origem_id, local_destino_id, data_criacao, status, motivo_recusa, volumes, data_autorizacao, autorizado_por, usuario_separacao_id, data_separacao, data_saida, data_recebimento, tipo_pedido, romaneio_id) FROM stdin;
10	79	19	2026-04-27 15:16:17.689082	RECEBIDO	\N	0	\N	\N	\N	\N	2026-04-28 15:15:44.59478	2026-04-28 17:04:54.63048	INFRA_PATRIMONIO	\N
53	90	19	2026-05-05 20:46:08.639865	EM_TRANSPORTE	\N	0	2026-05-05 21:26:26.532274	6	\N	\N	2026-05-13 09:52:27.981861	\N	SOLICITACAO	\N
18	79	26	2026-04-28 17:06:17.815681	RECEBIDO	\N	0	\N	\N	\N	\N	2026-04-28 17:07:10.848556	2026-04-28 17:07:33.775509	INFRA_PATRIMONIO	\N
44	6	19	2026-05-05 14:32:27.682282	RECEBIDO	\N	0	2026-05-05 14:32:27.682282	6	\N	\N	2026-05-05 14:33:24.933123	2026-05-05 14:34:03.056365	SAIDA_DIRETA	\N
19	79	26	2026-04-28 17:07:45.492588	RECEBIDO	\N	0	\N	\N	\N	\N	2026-04-28 17:07:53.231089	2026-04-28 17:09:03.908872	INFRA_PATRIMONIO	\N
45	6	19	2026-05-05 14:52:05.103641	RECEBIDO	\N	0	2026-05-05 14:52:05.103641	6	\N	\N	2026-05-05 14:53:29.513656	2026-05-05 14:54:20.307245	SAIDA_DIRETA	\N
4	79	19	2026-04-27 08:32:23.226127	RECEBIDO	\N	0	\N	\N	\N	\N	2026-04-27 08:32:34.257707	2026-04-27 08:33:38.942623	INFRA_PATRIMONIO	\N
57	107	47	2026-06-26 16:04:20.005878	RECEBIDO	\N	0	2026-06-26 16:04:20.005878	107	\N	\N	2026-06-26 16:05:03.67486	2026-06-26 16:05:25.875356	SAIDA_DIRETA	\N
5	79	26	2026-04-27 08:34:26.599656	RECEBIDO	\N	0	\N	\N	\N	\N	2026-04-27 08:34:35.675482	2026-04-27 08:35:21.968634	INFRA_PATRIMONIO	\N
38	90	19	2026-05-04 14:28:31.755171	RECEBIDO	\N	0	2026-05-04 14:28:42.185377	6	\N	\N	2026-05-04 14:28:52.894298	2026-05-04 14:29:20.598077	SOLICITACAO	\N
6	79	19	2026-04-27 08:56:23.554218	RECEBIDO	\N	0	\N	\N	\N	\N	2026-04-27 08:56:35.949379	2026-04-27 08:56:55.89569	INFRA_PATRIMONIO	\N
46	6	19	2026-05-05 14:58:01.866611	RECEBIDO	\N	0	2026-05-05 14:58:01.866611	6	\N	\N	2026-05-05 14:59:05.039681	2026-05-05 14:59:17.378929	SAIDA_DIRETA	\N
58	6	47	2026-06-30 11:32:35.418979	RECEBIDO	\N	0	2026-06-30 11:32:35.418979	6	\N	\N	2026-06-30 11:33:10.299455	2026-06-30 11:33:29.119517	SAIDA_DIRETA	\N
47	6	19	2026-05-05 15:01:41.624562	RECEBIDO	\N	0	2026-05-05 15:01:41.624562	6	\N	\N	2026-05-05 15:01:56.943286	2026-05-05 15:02:14.792783	SAIDA_DIRETA	\N
59	27	10	2026-09-01 14:28:13.841933	AGUARDANDO_AUTORIZACAO	\N	0	\N	\N	\N	\N	\N	\N	SOLICITACAO	\N
49	79	19	2026-05-05 16:05:29.214689	RECEBIDO	\N	0	\N	\N	\N	\N	2026-05-05 16:05:40.486511	2026-05-05 16:06:03.96059	INFRA_PATRIMONIO	\N
60	27	10	2026-09-01 14:29:48.900999	AGUARDANDO_AUTORIZACAO	\N	0	\N	\N	\N	\N	\N	\N	SOLICITACAO	\N
61	50	40	2026-09-28 16:00:50.876143	AGUARDANDO_AUTORIZACAO	\N	0	\N	\N	\N	\N	\N	\N	SOLICITACAO	\N
51	6	22	2026-05-05 16:30:46.360011	RECEBIDO	\N	0	2026-05-05 16:30:46.360011	6	\N	\N	2026-05-05 16:32:11.588348	2026-05-05 16:32:47.267096	SAIDA_DIRETA	\N
39	38	22	2026-05-04 15:02:12.199982	RECEBIDO	\N	0	2026-05-04 15:04:48.883643	6	\N	\N	2026-05-04 15:05:52.243884	2026-05-04 15:07:39.356681	SOLICITACAO	\N
50	90	19	2026-05-05 16:10:23.826472	COLETA_LIBERADA	\N	0	2026-05-05 16:31:11.361164	6	\N	\N	2026-05-05 17:25:03.18306	\N	SOLICITACAO	\N
52	90	19	2026-05-05 20:38:49.702275	COLETA_LIBERADA	\N	0	2026-05-05 20:43:04.289014	6	\N	\N	2026-05-05 20:44:28.755803	\N	SOLICITACAO	\N
54	41	26	2026-05-06 15:41:52.952507	RECEBIDO	\N	0	2026-05-06 15:42:06.879208	6	\N	\N	2026-05-06 15:42:31.560089	2026-05-06 15:42:44.718791	SOLICITACAO	\N
55	41	26	2026-05-06 15:45:02.119409	RECEBIDO	\N	0	2026-05-06 15:45:25.167606	6	\N	\N	2026-05-06 15:45:50.652307	2026-05-06 15:46:08.277266	SOLICITACAO	\N
56	79	19	2026-05-06 15:55:29.944463	RECEBIDO	\N	0	\N	\N	\N	\N	2026-05-06 15:55:37.224502	2026-05-06 15:55:55.791462	INFRA_PATRIMONIO	\N
48	38	22	2026-05-05 15:59:39.866779	EM_TRANSPORTE	\N	0	2026-05-05 16:31:06.3712	6	\N	\N	2026-05-11 08:49:47.645342	\N	SOLICITACAO	\N
40	6	22	2026-05-04 15:32:43.435439	RECEBIDO	\N	0	2026-05-04 15:32:43.435439	6	\N	\N	2026-05-04 15:53:00.563056	2026-05-04 15:54:28.425265	SAIDA_DIRETA	\N
41	6	19	2026-05-04 15:33:18.915245	RECEBIDO	\N	0	2026-05-04 15:33:18.915245	6	\N	\N	2026-05-04 15:53:04.175715	2026-05-04 15:55:40.84982	SAIDA_DIRETA	\N
42	79	19	2026-05-04 16:03:40.825891	RECEBIDO	\N	0	\N	\N	\N	\N	2026-05-04 16:03:55.239668	2026-05-04 16:05:11.170382	INFRA_PATRIMONIO	\N
43	90	19	2026-05-05 14:09:19.094279	RECEBIDO	\N	0	2026-05-05 14:10:09.01087	6	\N	\N	2026-05-05 14:13:17.127388	2026-05-05 14:13:36.843703	SOLICITACAO	\N
\.


--
-- Data for Name: produtos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.produtos (id, nome, tipo, categoria_id, quantidade_estoque, alerta_minimo, local_id) FROM stdin;
1	KIT 1 - CRECHE	MATERIAL	6	0	10	37
2	KIT 2 - PRE	MATERIAL	6	0	10	37
3	KIT 3 - ENSINO FUNDAMENTAL ANOS INICIAIS	MATERIAL	6	0	10	37
4	KIT 4 - ENSINO FUNDAMENTAL ANOS FINAIS	MATERIAL	6	0	10	37
5	KIT 5 - EJA	MATERIAL	6	0	10	37
6	KIT 6 - PROFESSOR	MATERIAL	6	0	10	37
17	CADEIRA JACARE	PATRIMONIO	\N	10	0	37
7	CAMISA	UNIFORMES	1	-7300	5	37
11	CASACO	UNIFORMES	1	-7300	5	37
12	MEIAS	UNIFORMES	1	-7310	5	37
8	REGATA	UNIFORMES	1	-7114	5	37
10	SHORT	UNIFORMES	1	-8700	5	37
9	SHORT SAIA	UNIFORMES	1	-7300	5	37
13	CALCA FEM	UNIFORMES	1	-10452	5	37
14	CALCA MAS	UNIFORMES	1	-7452	5	37
15	TENIS	UNIFORMES	1	-11461	5	37
\.


--
-- Data for Name: professores; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.professores (id, nome, local_id, status, matric, data_entrega_kit6, local_entrega_kit6) FROM stdin;
1	TESTE	\N	ATIVO	123456	\N	\N
3	ALEATORIO	\N	ATIVO		\N	\N
2	SDFASDDDS	\N	ATIVO	E4333	2026-05-04 16:10:21.894591	36
\.


--
-- Data for Name: remessa_itens; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.remessa_itens (id, remessa_id, produto_id, tamanho, quantidade_enviada) FROM stdin;
\.


--
-- Data for Name: remessas; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.remessas (id, pedido_id, usuario_id, data_saida, veiculo_info) FROM stdin;
\.


--
-- Data for Name: romaneios; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.romaneios (id, usuario_estoque_id, motorista_nome, veiculo_placa, data_saida, status) FROM stdin;
\.


--
-- Data for Name: setores; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.setores (id, nome, local_id) FROM stdin;
12	ALMOXARIFADO	37
13	SALA 01	26
16	COORDENACAO	39
17	SALA DOS PROFESSORES	39
18	SECRETARIA	53
19	DIRETORIA	53
20	SALA DOS PROFESSORES	53
21	SALA DE ORIENTACAO	53
22	SECRETARIA	1
23	SALA DOS PROFESSORES	1
24	SECRETARIA	2
25	OFICINA 4	2
26	ACOLHIMENTO	4
27	DIRETORIA	4
28	SALA DOS PROFESSORES	4
29	SECRETARIA	4
30	DIRETORIA	25
31	SALA DE ORIENTACAO	25
32	SALA DOS PROFESSORES	25
33	SECRETARIA	25
34	COORDENACAO	5
35	DIRETORIA	5
36	SALA DOS PROFESSORES	5
37	AREA TECNICA	40
38	COORDENACAO	40
39	DIRETORIA	40
40	ESTUDIO	40
41	SALA 401	40
42	DIRECAO	26
43	SALA DA ORIENTACAO	26
44	COORDENACAO	26
45	SALA DOS PROFESSORES	26
46	SALA MAKER	26
47	SECRETARIA	26
48	SALA DOS PROFESSORES	6
49	SECRETARIA	6
50	DIRETORIA	7
51	SALA DE RECURSOS	7
52	SECRETARIA	7
53	SALA DE LEITURA	8
54	SALA DOS PROFESSORES	8
55	SECRETARIA	8
56	DIRETORIA	9
57	SALA DOS PROFESSORES	9
58	SECRETARIA	9
59	DIRETORIA	10
60	SALA DE ORIENTACAO	10
61	SECRETARIA	10
62	SALA DE ORIENTACAO	11
63	SALA DOS PROFESSORES	11
64	SECRETARIA	11
65	ORIENTACAO	12
66	SALA DOS PROFESSORES	12
67	SECRETARIA	12
68	SALA DOS PROFESSORES	13
69	DIRETORIA	13
70	SECRETARIA	13
71	SALA DE ORIENTACAO	14
72	SECRETARIA	14
73	TEATRO	14
74	SALA DE ORIENTACAO	15
75	SECRETARIA	15
76	DIRETORIA	16
77	SECRETARIA	16
78	DIRETORIA	18
79	SALA DE ORIENTACAO	18
80	SALA DOS PROFESSORES	18
81	SECRETARIA	18
82	INTEGRAL	17
83	SALA DE ORIENTACAO	17
84	SALA DOS PROFESSORES	17
85	SECRETARIA	17
86	SECRETARIA	19
87	SALA DE LEITURA	20
88	SALA DOS PROFESSORES	20
14	DIRETORIA	19
15	BIBLIOTECA	19
89	SECRETARIA	20
90	SALA DE ORIENTACAO	21
91	SALA DOS PROFESSORES	21
92	SECRETARIA	21
93	DIRETORIA	22
94	SALA DE XEROX	22
95	SECRETARIA	22
96	DIRETORIA	24
97	SALA DOS PROFESSORES	24
98	SECRETARIA	24
99	DIRETORIA	27
100	SALA DOS PROFESSORES	27
101	SECRETARIA	27
102	DIRETORIA	28
103	SALA DA DIRECAO	28
104	SALA DE ORIENTACAO	28
105	SALA DOS PROFESSORES	28
106	SECRETARIA	28
107	SALA DE ORIENTACAO	29
108	SECRETARIA	29
109	COORDENACAO	29
110	COORDENACAO	23
111	DIRETORIA	23
112	DIRETORIA	30
113	SALA DE ORIENTACAO	30
114	BIBLIOTECA	31
115	DIRETORIA	31
116	SALA DOS PROFESSORES	31
117	SECRETARIA	31
118	DIRETORIA	32
119	SALA DOS PROFESSORES	32
120	SECRETARIA	32
121	DIRETORIA 1	33
122	DIRETORIA 2	33
123	SALA DE AULA 3  - 2º ANDAR	33
124	SALA DOS PROFESSORES	33
125	SECRETARIA	33
126	DIRETORIA	34
127	SALA DE RECURSOS	34
128	SECRETARIA	34
129	DIRETORIA	35
130	SALA DE ORIENTACAO	35
131	SECRETARIA	35
132	ESCRITORIO DO GALPAO	37
133	DIRETORIA	21
134	ASTEC	58
135	CONSELHOS	43
136	CONTROLADORIA	59
137	LICITACAO	60
138	DEP EDUCACAO	41
139	FINANCEIRO	45
140	GABINETE	54
141	INFRA-ESTRUTURA	38
142	PROTOCOLO	55
143	MATRICULA	42
144	RECURSOS HUMANOS	44
145	ADMINISTRACAO	36
146	NUTRICAO	56
147	TRANSPORTE ESCOLAR	46
148	INOVACAO E TECNOLOGIA	47
149	SUPERVISAO	57
\.


--
-- Data for Name: turmas; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.turmas (id, etapa_id, nome, local_id, ano_letivo, qtd_alunos, qtd_recebeu_material, qtd_recebeu_uniforme, data_entrega_material, data_entrega_uniforme) FROM stdin;
21	7	301	47	2026	30	30	0	2026-06-30 11:34:13.451402-03	\N
22	13	901	47	2026	30	5	0	2026-07-03 14:41:04.423763-03	\N
\.


--
-- Data for Name: usuarios; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.usuarios (id, nome, senha, perfil, local_id, status) FROM stdin;
1	SUPERVISOR	1234	super	36	ativo
6	SUELLEN	SEMED	admin	36	ativo
7	SHARLINE	SEMED	admin	36	ativo
8	ELIEL	SEMED	estoque	37	ativo
9	RONI	SEMED	estoque	37	ativo
18	DANIELLE FIRMINO	1234cl	escola	1	ativo
20	TEREZINHA MALAQUIAS	1234go	escola	4	ativo
23	JOAO BATISTA	1234ak	escola	5	ativo
25	DEMETRIO MOREIRA	1234cc	escola	7	ativo
26	CINTIA MELO	1234mb	escola	8	ativo
28	PRISCILA LISBOA	1234jb	escola	11	ativo
32	ROSIMARY FIDELIS	1234ow	escola	16	ativo
33	ROSENI PAIVA	1234pa	escola	18	ativo
34	ALESSANDRA GOUVEA	1234pf	escola	17	ativo
36	ELAINE PEDRINA	1234gp	escola	20	ativo
37	LUCIANA BATISTA	1234jf	escola	21	ativo
38	MARCELLA GUIMARAES	1234lm	escola	22	ativo
43	ANA PAULA VIEIRA	1234mx	escola	28	ativo
45	SANDRA CARTONILHO	1234sj	escola	32	ativo
46	VIVIANE NASCIMENTO	2206nc	escola	33	ativo
47	TAMIRES ROCHA	1234ti	escola	34	ativo
51	ALINE NEVES	1234vs	escola	30	ativo
53	AMANDA SANTANA	1234caeeq	escola	39	ativo
27	JANETE PRIMO	1234jp	escola	10	ativo
48	CONCEICAO ADRIELE	waldick2026	escola	35	ativo
50	VALERIA MACHADO	Seokjin04@	escola	40	ativo
109	JEANNE	26	escola	14	ativo
41	ADRIANA DUTRA	carafeia	escola	26	ativo
24	SONIA SILVA	1605sr	escola	6	ativo
56	SADM	SEMED	escola	36	ativo
57	SINF	SEMED	escola	38	ativo
58	SDE	SEMED	escola	41	ativo
59	SMAT	SEMED	escola	42	ativo
60	SCON	SEMED	escola	43	ativo
61	SRH	SEMED	escola	44	ativo
62	SFIN	SEMED	escola	45	ativo
63	SCOP	SEMED	escola	48	ativo
64	STRA	SEMED	escola	46	ativo
65	STI	SEMED	escola	47	ativo
44	CATARINE GUSMAO	949920	escola	29	ativo
72	SANDRO	ONWCEMS1*	impres	47	ativo
74	IEDA OLIVEIRA	1234vg	escola	3	ativo
76	ALEX	ONWCEMS1*	dti	47	ativo
127	TECINOV	1	humanos	47	ativo
78	PATRICIA	RH	humanos	44	ativo
5	ANAPAULA	SEMED	logistica	38	ativo
77	ELIEL2	ELIEL	escola	37	inativo
79	INFRA	SEMED	logistica	38	ativo
81	EMALAN	SEMED	escola	5	ativo
82	EMEXPEDITO	SEMED	escola	31	ativo
83	EMWASHINGTON	SEMED	escola	25	ativo
84	EMUBIRAJARA	SEMED	escola	24	ativo
30	ANA	10	escola	14	ativo
85	PERO	SEMED	escola	26	ativo
86	SANDROESTOQUE	SEMED	estoque	37	ativo
87	TESTEESCOLA	SEMED	escola	37	ativo
88	CLEDON	SEMED	escola	7	ativo
89	METODISTA	SEMED	escola	14	ativo
90	PIRRO	SEMED	escola	19	ativo
14	MYTSE	2206	dti	36	ativo
93	GABRIEL	S	impres	47	ativo
94	SCINTILLA	semed	escola	29	ativo
92	WP	ONWCEMS1*	impres	36	inativo
39	RENATA DA SILVA	ubir2004	escola	24	ativo
95	GABRIEL2	semed	dti	47	ativo
52	MAR	1234	escola	23	ativo
104	FABIANA	123	escola	52	ativo
96	LUCAS	LUCAS	impres	47	ativo
40	LETICIA	123	escola	25	ativo
128	SPV	1	humanos	57	ativo
105	LUCAS2	1234	impres	\N	ativo
107	SU2	SEMED	admin	\N	ativo
129	GLPAT	1	humanos	37	ativo
31	VIVIAN CARLA	1234ml	escola	53	ativo
19	AB	123	escola	15	ativo
80	EMMONTEIRO	SEMED	escola	15	inativo
16	GUILHERME	16061968	impres	36	inativo
101	MANUSILVA	91908670	dti	47	inativo
103	ASPP	ONWCEMS1*	estoque	47	inativo
29	ADRIANA FELIPE	1234lc	escola	13	inativo
108	CRECHE ANA CLAUDIA	semed	escola	53	ativo
22	CRIS	123	escola	31	ativo
110	CATIA	5403	escola	9	ativo
42	VER	123	escola	27	ativo
49	LYC	123	escola	12	ativo
35	CAMILA	10	escola	19	ativo
111	ALINE4	8004	escola	13	ativo
15	WALLACE	semed	dti	36	ativo
100	LUCAS1	041221	impres	47	ativo
112	DANIEL	qwe123	dti	\N	ativo
102	ALINE	123	escola	2	ativo
113	SEDE	1234	escola	61	ativo
114	ASTEC	1	humanos	58	ativo
115	CONSELHOS	1	humanos	43	ativo
116	CONTROLADORIA	1	humanos	59	ativo
117	LICITACAO	1	humanos	60	ativo
118	FINANCEIRO	1	humanos	45	ativo
119	GABINETE	1	humanos	54	ativo
120	INF	1	humanos	38	ativo
121	PROT	1	humanos	55	ativo
122	MATRIC	1	humanos	42	ativo
123	ADM	1	humanos	36	ativo
124	PEDAG	1	humanos	41	ativo
125	NUTRI	1	humanos	56	ativo
126	STE	1	humanos	46	ativo
\.


--
-- Name: alunos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.alunos_id_seq', 163, true);


--
-- Name: bens_contratados_historico_status_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.bens_contratados_historico_status_id_seq', 1, false);


--
-- Name: bens_contratados_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.bens_contratados_id_seq', 515, true);


--
-- Name: categorias_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.categorias_id_seq', 7, true);


--
-- Name: chamados_computador_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.chamados_computador_id_seq', 232, true);


--
-- Name: chamados_impressora_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.chamados_impressora_id_seq', 412, true);


--
-- Name: documentos_fiscais_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.documentos_fiscais_id_seq', 1, false);


--
-- Name: entregas_alunos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.entregas_alunos_id_seq', 414, true);


--
-- Name: entregas_professores_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.entregas_professores_id_seq', 1, false);


--
-- Name: estoque_grades_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.estoque_grades_id_seq', 1, false);


--
-- Name: estoque_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.estoque_id_seq', 1, false);


--
-- Name: estoque_individual_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.estoque_individual_id_seq', 1, false);


--
-- Name: estoque_por_local_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.estoque_por_local_id_seq', 8327, true);


--
-- Name: estoque_tamanhos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.estoque_tamanhos_id_seq', 1, false);


--
-- Name: etapas_ensino_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.etapas_ensino_id_seq', 22, true);


--
-- Name: grade_horaria_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.grade_horaria_id_seq', 1, false);


--
-- Name: historico_detalhes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.historico_detalhes_id_seq', 2023, true);


--
-- Name: historico_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.historico_id_seq', 77, true);


--
-- Name: historico_log_pedidos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.historico_log_pedidos_id_seq', 1, false);


--
-- Name: historico_movimentacoes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.historico_movimentacoes_id_seq', 1, false);


--
-- Name: impressoras_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.impressoras_id_seq', 71, true);


--
-- Name: ir_arquivos_split_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.ir_arquivos_split_id_seq', 1, false);


--
-- Name: ir_auditoria_acessos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.ir_auditoria_acessos_id_seq', 1, false);


--
-- Name: itens_pedido_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.itens_pedido_id_seq', 1336, true);


--
-- Name: locais_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.locais_id_seq', 61, true);


--
-- Name: log_status_pedidos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.log_status_pedidos_id_seq', 178, true);


--
-- Name: patrimonios_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.patrimonios_id_seq', 1010, true);


--
-- Name: pedido_itens_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.pedido_itens_id_seq', 1, false);


--
-- Name: pedido_remessa_itens_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.pedido_remessa_itens_id_seq', 1031, true);


--
-- Name: pedido_remessas_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.pedido_remessas_id_seq', 63, true);


--
-- Name: pedidos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.pedidos_id_seq', 61, true);


--
-- Name: produtos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.produtos_id_seq', 17, true);


--
-- Name: professores_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.professores_id_seq', 3, true);


--
-- Name: remessa_itens_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.remessa_itens_id_seq', 1, false);


--
-- Name: remessas_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.remessas_id_seq', 1, false);


--
-- Name: romaneios_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.romaneios_id_seq', 20, true);


--
-- Name: setores_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.setores_id_seq', 149, true);


--
-- Name: turmas_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.turmas_id_seq', 22, true);


--
-- Name: usuarios_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.usuarios_id_seq', 129, true);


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

\unrestrict ozifucEf3XE0iOvusBt2EZvYHQWJ2Af6rc75cp6GoIid2a4BJ1gVMAtc7aZOwf7

