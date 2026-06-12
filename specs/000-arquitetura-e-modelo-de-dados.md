# Spec 000 — Arquitetura, scaffolding e modelo de dados unificado

**Fase:** Fundação · **Prioridade:** P0 (bloqueia todas as demais) · **Status:** 📋 não iniciado

## Objetivo

Criar o esqueleto do monorepo, a infraestrutura mínima e o **modelo de dados unificado** que normaliza tenders de fontes heterogêneas (TED, PNCP e, depois, DNCP/AR/UY) num único schema consultável.

## Escopo

**Inclui:** scaffolding do monorepo, migrações iniciais do Postgres, schema unificado de tenders/awards/summaries, contratos de tipos compartilhados, setup de CI básico, `.env.example`.
**Não inclui:** qualquer ingestão real (specs 010/011), UI (spec 050).

## Decisões de arquitetura

1. **Monorepo** com `apps/web` (Next.js + TS), `pipelines` (Python 3.12 + Dagster, gerenciado com `uv`), `packages/shared` (schemas espelhados: zod no TS, pydantic no Python — gerados a partir de uma definição única quando viável), `db/` (migrações SQL + RLS), `infra/`, `content/`.
2. **Padrão adapter para fontes:** cada fonte implementa a interface `SourceAdapter` (fetch incremental → registros brutos → função `normalize()` → `UnifiedTender`). TED e PNCP são os dois primeiros adapters; a spec 110 adiciona os demais sem tocar o núcleo.
3. **Raw + normalizado:** sempre persistir o payload bruto (`raw jsonb`) ao lado do registro normalizado, para reprocessamento sem re-fetch.
4. **Dinheiro:** armazenar `value_amount numeric(18,2)` + `currency char(3)`; nunca float. Conversões cambiais ficam em tabela própria (spec 021).
5. **Tempo:** tudo em UTC no banco; timezone só na apresentação.
6. **Identidade do tender:** chave natural por fonte (`source`, `source_id`) com unique constraint — `numeroControlePNCP` para PNCP, publication number para TED.

## Modelo de dados (migração inicial — SQL de referência)

```sql
create type tender_source as enum ('TED','PNCP');           -- estender na spec 110
create type tender_status as enum ('open','closed','awarded','cancelled','unknown');

create table tenders (
  id              uuid primary key default gen_random_uuid(),
  source          tender_source not null,
  source_id       text not null,                 -- numeroControlePNCP | TED publication number
  source_url      text,
  title           text,
  description     text,                          -- objetoCompra | título/short description do aviso
  buyer_name      text,
  buyer_tax_id    text,                          -- CNPJ no BR; identificador da entidade na UE
  buyer_country   char(2) not null,              -- ISO 3166-1
  buyer_region    text,                          -- UF (BR) | NUTS (UE)
  procedure_type  text,                          -- modalidadeNome | tipo de procedimento eForms
  modality_code   smallint,                      -- PNCP 1..13; null para TED
  cpv_codes       text[] default '{}',
  catmat_codes    text[] default '{}',
  value_amount    numeric(18,2),
  value_currency  char(3),
  value_is_secret boolean default false,         -- PNCP orcamentoSigiloso → true
  published_at    timestamptz,
  opening_at      timestamptz,                   -- dataAberturaProposta
  deadline_at     timestamptz,                   -- dataEncerramentoProposta | deadline eForms
  status          tender_status default 'unknown',
  language        char(2),                       -- idioma do texto original
  agreement_flag  text,                          -- spec 021: 'covered'|'below_threshold'|'excluded'|'check'
  raw             jsonb not null,
  ingested_at     timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  unique (source, source_id)
);
create index on tenders (buyer_country, deadline_at);
create index on tenders using gin (cpv_codes);

create table tender_documents (
  id          uuid primary key default gen_random_uuid(),
  tender_id   uuid not null references tenders(id) on delete cascade,
  doc_type    text,            -- PNCP tipoDocumento: 2=Edital, 4=Termo de Referência, 6=Projeto Básico…
  source_url  text not null,
  storage_path text,           -- cópia no storage, se baixado
  text_extracted boolean default false
);

create table tender_summaries (
  tender_id   uuid not null references tenders(id) on delete cascade,
  lang        char(2) not null,                  -- 'pt','en','es'…
  summary     jsonb not null,                    -- estrutura definida na spec 020
  model       text not null,                     -- ex.: deepseek/deepseek-v4-pro
  created_at  timestamptz not null default now(),
  primary key (tender_id, lang)
);

create table awards (
  id            uuid primary key default gen_random_uuid(),
  tender_id     uuid references tenders(id),
  source        tender_source not null,
  source_id     text not null,
  winner_name   text,
  winner_tax_id text,
  winner_country char(2),
  award_amount  numeric(18,2),
  award_currency char(3),
  awarded_at    timestamptz,
  contract_end_at timestamptz,                   -- base do renewal radar (spec 081)
  raw           jsonb not null,
  unique (source, source_id)
);
```

Tabelas de usuários/orgs/assinaturas: spec 040. Embeddings: spec 060. Mapeamento CPV↔CATMAT: spec 061.

## Requisitos do scaffolding

- `pnpm` workspace + Next.js App Router com TypeScript estrito, Tailwind, shadcn/ui inicializados.
- `pipelines/` com Dagster mínimo (um asset "hello" + `uv run dagster dev` funcionando).
- Postgres 16+ com pgvector sobe localmente via Docker Compose (mesma imagem que irá ao VPS); ferramenta de migração SQL: ✅ RESOLVIDO (12/06/2026) **dbmate v2.33.0** — ver seção Resoluções; `pnpm db:migrate` = `dbmate up`; RLS habilitado por padrão em todas as tabelas (políticas reais na spec 040 — até lá, acesso só pela role dedicada da aplicação).
- CI (GitHub Actions): lint, typecheck, `vitest`, `pytest` em PRs.
- `.env.example` com as variáveis do CLAUDE.md.
- `infra/`: Docker Compose para o VPS Hetzner com serviços `db` (Postgres + pgvector, volume persistente), `dagster` e `web`, mais os Dockerfiles correspondentes (deploy detalhado é tarefa do `devops-engineer`).

## Critérios de aceite

1. `pnpm dev`, `pnpm test`, `pnpm lint`, `pnpm typecheck` e `uv run pytest` rodam limpos no repo recém-clonado.
2. Migração inicial aplica num Postgres vazio (container local) sem erros; constraints únicas impedem duplicata de (source, source_id).
3. `UnifiedTender` existe como tipo zod e modelo pydantic com os mesmos campos, e há teste que valida um fixture TED e um fixture PNCP contra ambos.
4. CI verde num PR de exemplo.

## Riscos / verificar antes de codar

- ✅ RESOLVIDO (12/06/2026): campos eForms para `deadline_at`/`procedure_type` — ver detalhes completos na spec 010; aqui, manter os campos nullable como planejado.
- ✅ RESOLVIDO (12/06/2026): estratégia de tipos compartilhados — espelho manual zod + pydantic; ver seção Resoluções abaixo.

## Resoluções de verificação (12/06/2026)

### Ferramenta de migração SQL
- **Item:** ⚠️ DECIDIR — dbmate, golang-migrate, Alembic ou Drizzle Kit
- **Resolução:** **dbmate v2.33.0** (SQL puro, `-- migrate:up`/`-- migrate:down` num arquivo por migração; devDependency npm `dbmate`; `pnpm db:migrate` = `dbmate up`; lê `DATABASE_URL`; cria tabela `schema_migrations`; gera `schema.sql` para commitar). Convenção de nomeação: `db/migrations/<timestamp>_<nome>.sql`.
- **Descartados:**
  - `golang-migrate` — sem pacote npm, estado "dirty" requer resolução manual;
  - `Alembic` — acopla a Python/ORM, separa o schema da linguagem principal;
  - `Drizzle Kit` — orientado a codegen TS, inadequado para RLS manual.
- **Fontes:** github.com/amacneil/dbmate · npmjs.com/package/dbmate
- **Confiança:** alta

### Tipos compartilhados (zod + pydantic)
- **Item:** ⚠️ VERIFICAR — geração automática zod→pydantic vs. espelho manual
- **Resolução:** **espelho manual com teste de contrato por fixtures duplas** (já era critério de aceite). Estrutura: `packages/shared/unified-tender.ts` (zod), `packages/shared/unified_tender.py` (pydantic), `packages/shared/fixtures/tender_ted_sample.json` e `tender_pncp_sample.json`; teste vitest chama `.parse()` e pytest chama `.model_validate()` nas mesmas fixtures. Codegen adiado — reavaliar se o schema passar de ~50 campos.
- **Não usar:** `z.fromJSONSchema()` (experimental/instável).
- **Fontes:** zod.dev/json-schema · pypi.org/project/datamodel-code-generator
- **Confiança:** alta

### Campos eForms para deadline_at / procedure_type / valor
- **Item:** ⚠️ VERIFICAR — campos corretos do eForms
- **Resolução:** verificado via Search API v3 — detalhes registrados na spec 010 (campos achatados da API cobrem ambos os schemas eForms e legado). Aqui, manter `deadline_at`, `procedure_type`, `value_amount` nullable como planejado.
- **Confiança:** alta (ver spec 010 para mapeamento completo)
