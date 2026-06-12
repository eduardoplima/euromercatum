\restrict dbmate

-- Dumped from database version 16.14 (Debian 16.14-1.pgdg12+1)
-- Dumped by pg_dump version 16.14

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
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


--
-- Name: vector; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS vector WITH SCHEMA public;


--
-- Name: EXTENSION vector; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION vector IS 'vector data type and ivfflat and hnsw access methods';


--
-- Name: tender_source; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.tender_source AS ENUM (
    'TED',
    'PNCP'
);


--
-- Name: tender_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.tender_status AS ENUM (
    'open',
    'closed',
    'awarded',
    'cancelled',
    'unknown'
);


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: awards; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.awards (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tender_id uuid,
    source public.tender_source NOT NULL,
    source_id text NOT NULL,
    winner_name text,
    winner_tax_id text,
    winner_country character(2),
    award_amount numeric(18,2),
    award_currency character(3),
    awarded_at timestamp with time zone,
    contract_end_at timestamp with time zone,
    raw jsonb NOT NULL
);


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: tender_documents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tender_documents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tender_id uuid NOT NULL,
    doc_type text,
    source_url text NOT NULL,
    storage_path text,
    text_extracted boolean DEFAULT false NOT NULL
);


--
-- Name: tender_summaries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tender_summaries (
    tender_id uuid NOT NULL,
    lang character(2) NOT NULL,
    summary jsonb NOT NULL,
    model text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: tenders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tenders (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    source public.tender_source NOT NULL,
    source_id text NOT NULL,
    source_url text,
    title text,
    description text,
    buyer_name text,
    buyer_tax_id text,
    buyer_country character(2) NOT NULL,
    buyer_region text,
    procedure_type text,
    modality_code smallint,
    cpv_codes text[] DEFAULT '{}'::text[] NOT NULL,
    catmat_codes text[] DEFAULT '{}'::text[] NOT NULL,
    value_amount numeric(18,2),
    value_currency character(3),
    value_is_secret boolean DEFAULT false NOT NULL,
    published_at timestamp with time zone,
    opening_at timestamp with time zone,
    deadline_at timestamp with time zone,
    status public.tender_status DEFAULT 'unknown'::public.tender_status NOT NULL,
    language character(2),
    agreement_flag text,
    raw jsonb NOT NULL,
    ingested_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: awards awards_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.awards
    ADD CONSTRAINT awards_pkey PRIMARY KEY (id);


--
-- Name: awards awards_source_source_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.awards
    ADD CONSTRAINT awards_source_source_id_key UNIQUE (source, source_id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: tender_documents tender_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_documents
    ADD CONSTRAINT tender_documents_pkey PRIMARY KEY (id);


--
-- Name: tender_summaries tender_summaries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_summaries
    ADD CONSTRAINT tender_summaries_pkey PRIMARY KEY (tender_id, lang);


--
-- Name: tenders tenders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenders
    ADD CONSTRAINT tenders_pkey PRIMARY KEY (id);


--
-- Name: tenders tenders_source_source_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenders
    ADD CONSTRAINT tenders_source_source_id_key UNIQUE (source, source_id);


--
-- Name: awards_tender_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX awards_tender_id_idx ON public.awards USING btree (tender_id);


--
-- Name: tender_documents_tender_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tender_documents_tender_id_idx ON public.tender_documents USING btree (tender_id);


--
-- Name: tenders_buyer_country_deadline_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tenders_buyer_country_deadline_at_idx ON public.tenders USING btree (buyer_country, deadline_at);


--
-- Name: tenders_cpv_codes_gin_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tenders_cpv_codes_gin_idx ON public.tenders USING gin (cpv_codes);


--
-- Name: awards awards_tender_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.awards
    ADD CONSTRAINT awards_tender_id_fkey FOREIGN KEY (tender_id) REFERENCES public.tenders(id);


--
-- Name: tender_documents tender_documents_tender_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_documents
    ADD CONSTRAINT tender_documents_tender_id_fkey FOREIGN KEY (tender_id) REFERENCES public.tenders(id) ON DELETE CASCADE;


--
-- Name: tender_summaries tender_summaries_tender_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_summaries
    ADD CONSTRAINT tender_summaries_tender_id_fkey FOREIGN KEY (tender_id) REFERENCES public.tenders(id) ON DELETE CASCADE;


--
-- Name: awards; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.awards ENABLE ROW LEVEL SECURITY;

--
-- Name: awards awards_app_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY awards_app_all ON public.awards TO euromercatum_app USING (true) WITH CHECK (true);


--
-- Name: tender_documents; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.tender_documents ENABLE ROW LEVEL SECURITY;

--
-- Name: tender_documents tender_documents_app_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tender_documents_app_all ON public.tender_documents TO euromercatum_app USING (true) WITH CHECK (true);


--
-- Name: tender_summaries; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.tender_summaries ENABLE ROW LEVEL SECURITY;

--
-- Name: tender_summaries tender_summaries_app_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tender_summaries_app_all ON public.tender_summaries TO euromercatum_app USING (true) WITH CHECK (true);


--
-- Name: tenders; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.tenders ENABLE ROW LEVEL SECURITY;

--
-- Name: tenders tenders_app_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenders_app_all ON public.tenders TO euromercatum_app USING (true) WITH CHECK (true);


--
-- PostgreSQL database dump complete
--

\unrestrict dbmate


--
-- Dbmate schema migrations
--

INSERT INTO public.schema_migrations (version) VALUES
    ('0001');
