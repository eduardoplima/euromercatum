-- migrate:up

-- Extensions ---------------------------------------------------------------
-- pgvector ships with the pgvector/pgvector:pg16 image; needed by spec 060
-- (embeddings) but installed here so the foundation image matches the VPS.
create extension if not exists vector;
-- gen_random_uuid() is in core since pg13, but pgcrypto is kept explicit for
-- environments where the core function might be unavailable.
create extension if not exists pgcrypto;

-- Dedicated application role -----------------------------------------------
-- All app traffic uses this non-superuser role. Until spec 040 ships real
-- org-scoped RLS policies, this role is the only data access path. The role is
-- created idempotently and owns no objects (objects are owned by the migration
-- runner / db owner), so RLS is meaningfully enforced against it.
do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'euromercatum_app') then
    create role euromercatum_app nologin;
  end if;
end
$$;

-- Enums --------------------------------------------------------------------
create type tender_source as enum ('TED', 'PNCP');        -- extended in spec 110
create type tender_status as enum ('open', 'closed', 'awarded', 'cancelled', 'unknown');

-- tenders ------------------------------------------------------------------
create table tenders (
  id              uuid primary key default gen_random_uuid(),
  source          tender_source not null,
  source_id       text not null,                 -- numeroControlePNCP | TED publication number
  source_url      text,
  title           text,
  description     text,                          -- objetoCompra | TED title/short description
  buyer_name      text,
  buyer_tax_id    text,                          -- CNPJ (BR) | entity identifier (EU)
  buyer_country   char(2) not null,              -- ISO 3166-1
  buyer_region    text,                          -- UF (BR) | NUTS (EU)
  procedure_type  text,                          -- modalidadeNome | eForms procedure type
  modality_code   smallint,                      -- PNCP 1..13; null for TED
  cpv_codes       text[] not null default '{}',
  catmat_codes    text[] not null default '{}',
  value_amount    numeric(18, 2),
  value_currency  char(3),
  value_is_secret boolean not null default false, -- PNCP orcamentoSigiloso -> true
  published_at    timestamptz,
  opening_at      timestamptz,                   -- dataAberturaProposta
  deadline_at     timestamptz,                   -- dataEncerramentoProposta | eForms deadline
  status          tender_status not null default 'unknown',
  language        char(2),                       -- original text language
  agreement_flag  text,                          -- spec 021: covered|below_threshold|excluded|check
  raw             jsonb not null,
  ingested_at     timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  unique (source, source_id)
);
create index tenders_buyer_country_deadline_at_idx on tenders (buyer_country, deadline_at);
create index tenders_cpv_codes_gin_idx on tenders using gin (cpv_codes);

-- tender_documents ---------------------------------------------------------
create table tender_documents (
  id             uuid primary key default gen_random_uuid(),
  tender_id      uuid not null references tenders (id) on delete cascade,
  doc_type       text,            -- PNCP tipoDocumento: 2=Edital, 4=Termo de Referencia, 6=Projeto Basico...
  source_url     text not null,
  storage_path   text,            -- copy in storage, if downloaded
  text_extracted boolean not null default false
);
create index tender_documents_tender_id_idx on tender_documents (tender_id);

-- tender_summaries ---------------------------------------------------------
create table tender_summaries (
  tender_id  uuid not null references tenders (id) on delete cascade,
  lang       char(2) not null,                   -- 'pt','en','es'...
  summary    jsonb not null,                     -- structure defined in spec 020
  model      text not null,                      -- e.g. deepseek/deepseek-v4-pro
  created_at timestamptz not null default now(),
  primary key (tender_id, lang)
);

-- awards -------------------------------------------------------------------
create table awards (
  id              uuid primary key default gen_random_uuid(),
  tender_id       uuid references tenders (id),
  source          tender_source not null,
  source_id       text not null,
  winner_name     text,
  winner_tax_id   text,
  winner_country  char(2),
  award_amount    numeric(18, 2),
  award_currency  char(3),
  awarded_at      timestamptz,
  contract_end_at timestamptz,                    -- basis for renewal radar (spec 081)
  raw             jsonb not null,
  unique (source, source_id)
);
create index awards_tender_id_idx on awards (tender_id);

-- Row Level Security -------------------------------------------------------
-- RLS is enabled on every table as a baseline discipline (spec 000). These
-- foundation tables hold PUBLIC procurement data shared across all orgs, so a
-- permissive policy grants the dedicated app role full access. Org-scoped user
-- data and its restrictive policies arrive in spec 040.
grant usage on schema public to euromercatum_app;
grant select, insert, update, delete on all tables in schema public to euromercatum_app;
alter default privileges in schema public
  grant select, insert, update, delete on tables to euromercatum_app;

alter table tenders          enable row level security;
alter table tender_documents enable row level security;
alter table tender_summaries enable row level security;
alter table awards           enable row level security;

create policy tenders_app_all on tenders
  for all to euromercatum_app using (true) with check (true);
create policy tender_documents_app_all on tender_documents
  for all to euromercatum_app using (true) with check (true);
create policy tender_summaries_app_all on tender_summaries
  for all to euromercatum_app using (true) with check (true);
create policy awards_app_all on awards
  for all to euromercatum_app using (true) with check (true);

-- migrate:down

drop policy if exists awards_app_all on awards;
drop policy if exists tender_summaries_app_all on tender_summaries;
drop policy if exists tender_documents_app_all on tender_documents;
drop policy if exists tenders_app_all on tenders;

drop table if exists awards;
drop table if exists tender_summaries;
drop table if exists tender_documents;
drop table if exists tenders;

drop type if exists tender_status;
drop type if exists tender_source;

revoke all on schema public from euromercatum_app;
-- The euromercatum_app role itself is intentionally NOT dropped on down: it may
-- be referenced by later migrations/policies. Dropping it is an ops decision.
