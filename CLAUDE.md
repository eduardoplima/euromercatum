# CLAUDE.md — Euromercatum

Micro-SaaS de inteligência em contratação pública transfronteiriça **PNCP (Brasil) ↔ TED (União Europeia)**, construído sobre o Acordo UE-Mercosul (iTA em aplicação provisória desde 01/05/2026). O produto ingere editais/avisos dos dois lados, traduz e resume via LLM, marca elegibilidade sob os thresholds do acordo e entrega alertas a empresas, consultorias e câmaras de comércio (modelo B2B2B).

Fundador solo. Cada decisão de implementação deve respeitar essa restrição: simplicidade operacional > sofisticação.

## Regras de ouro

1. **Specs primeiro.** Toda funcionalidade tem uma spec em `specs/`. Antes de implementar qualquer coisa, leia a spec correspondente por inteiro. Se a spec não existir, crie-a (seguindo o template das existentes) e peça revisão antes de codar.
2. **Não inventar endpoints, parâmetros ou campos de API.** PNCP, TED, Stripe, OpenRouter: se um detalhe não está na spec nem foi verificado no Swagger/docs oficiais, marque `⚠️ VERIFICAR` e confirme antes de usar. Itens já marcados `⚠️ VERIFICAR` nas specs **bloqueiam** a implementação daquele trecho até confirmação.
3. **Fora de escopo permanente** (decisão estratégica, não técnica): robô de lances, gestão completa de propostas, assessoria jurídica humana. Nunca implementar, nem como "extra".
4. **O produto informa, não aconselha juridicamente.** Todo texto voltado ao usuário sobre elegibilidade/thresholds deve ter tom informativo e disclaimer. O agente `procurement-domain-reviewer` revisa qualquer texto desse tipo antes do merge.
5. **Custo de LLM é restrição de produto.** Resumos são gerados uma vez por (tender, idioma) e cacheados/reutilizados entre clientes. Nunca gerar resumo on-demand sem checar o cache primeiro.
6. **Idiomas:** código, identificadores, commits e comentários em **inglês**; documentação interna (specs, este arquivo) em **português**; strings de UI via i18n (PT/EN no MVP, ES depois).
7. **Atribuição de dados:** TED é CC BY 4.0 — exibir atribuição. PNCP é dado público (Lei 14.133/2021) — citar fonte oficial e não implicar endosso governamental.
8. **Dados pessoais:** clientes UE → GDPR; clientes BR → LGPD. Todos os dados residem em Postgres self-hosted no VPS Hetzner (região UE). Nada de dados pessoais em logs.

## Stack

| Camada | Tecnologia | Notas |
|---|---|---|
| Ingestão/orquestração | Dagster (Python 3.12, `uv`) | Roda em VPS Hetzner |
| Banco | PostgreSQL self-hosted + pgvector | Container Docker no VPS Hetzner (UE), volume persistente |
| App web | Next.js (App Router) + Tailwind + shadcn/ui | TypeScript estrito; self-hosted no VPS (Docker, build `standalone`) |
| Auth | Self-hosted — **Better Auth** (decidido 12/06/2026; Auth.js em modo manutenção, guarda transferida à equipe Better Auth) | Magic link + Google; sessões no Postgres via `pg` Pool; spec 040 |
| Billing | Stripe | Checkout + Customer Portal |
| LLM (tradução+resumo) | DeepSeek via OpenRouter (`deepseek/deepseek-v4-pro`; fallback `deepseek/deepseek-v4-flash`) | Slug/preço verificados em 12/06/2026 ($0.435/$0.870 por 1M tokens, contexto 1M, json_object OK); ver spec 020 |
| Embeddings | BGE-M3 ou multilingual-e5 (self-hosted) | Decidir via A/B com editais reais; ver spec 060 |
| OCR/parsing de PDF | Docling | Editais brasileiros escaneados |
| E-mail transacional | **Resend** (decidido 12/06/2026; sending region UE eu-west-1, SDKs TS+Python, webhooks bounce) | Spec 030 |

**Princípio de infraestrutura (decisão do fundador, jun/2026):** 100% self-hosted num VPS Hetzner — sem BaaS. Postgres, auth, app e pipelines rodam em containers próprios; a responsabilidade por backups, sessões e segurança é integralmente do projeto (ver agentes `devops-engineer` e `backend-engineer`).

## Estrutura-alvo do repositório

```
euromercatum/
├── CLAUDE.md                  # este arquivo
├── README.md
├── specs/                     # specs de funcionalidades (fonte de verdade do produto)
├── .claude/agents/            # subagentes do Claude Code
├── apps/web/                  # Next.js
├── pipelines/                 # Dagster (assets, jobs, sensors)
├── packages/shared/           # tipos/esquemas compartilhados (zod + pydantic espelhados)
├── content/                   # conteúdo editorial (guias de elegibilidade, monitor regulatório) em MDX
├── db/                        # migrações SQL, políticas RLS
├── infra/                     # Docker, deploy Hetzner, CI
└── docs/research/             # cópias dos 3 relatórios de pesquisa (fonte de contexto)
```

Os diretórios `apps/`, `pipelines/`, `packages/`, `db/`, `infra/` ainda não existem — o scaffolding é parte da spec 000.

## Fluxo de trabalho com specs

1. **Ler** a spec inteira, incluindo "Riscos / verificar antes de codar".
2. **Planejar** (plan mode) e validar o plano contra os critérios de aceite da spec.
3. **Revisão de domínio:** se a tarefa tocar thresholds, elegibilidade, texto jurídico-informativo, prompts de resumo ou mapeamento CPV↔CATMAT, invocar `procurement-domain-reviewer` antes de implementar.
4. **Implementar** com testes (unitários no mínimo; integração para pipelines).
5. **QA:** invocar `qa-data-quality` para validar critérios de aceite e checagens de qualidade de dados.
6. **Atualizar o índice abaixo** (coluna Status) no mesmo PR/commit.

## Índice de specs

| Nº | Spec | Fase | Tier | Status |
|---|---|---|---|---|
| 000 | [Arquitetura e modelo de dados](specs/000-arquitetura-e-modelo-de-dados.md) | Fundação | — | 🚧 em andamento |
| 010 | [Ingestão TED](specs/010-ingestao-ted.md) | 1 (MVP) | todos | 📋 não iniciado |
| 011 | [Ingestão PNCP](specs/011-ingestao-pncp.md) | 1 (MVP) | todos | 📋 não iniciado |
| 020 | [Tradução e sumarização](specs/020-traducao-e-sumarizacao.md) | 1 (MVP) | todos | 📋 não iniciado |
| 021 | [Elegibilidade por thresholds do acordo](specs/021-elegibilidade-thresholds.md) | 1 (MVP) | todos | 📋 não iniciado |
| 030 | [Alertas e digests por e-mail](specs/030-alertas-e-digests.md) | 1 (MVP) | todos | 📋 não iniciado |
| 040 | [Auth e billing](specs/040-auth-e-billing.md) | 1 (MVP) | todos | 📋 não iniciado |
| 050 | [Frontend webapp](specs/050-frontend-webapp.md) | 1 (MVP) | todos | 📋 não iniciado |
| 060 | [Matching semântico](specs/060-matching-semantico.md) | 2 | Pro+ | 📋 não iniciado |
| 061 | [Mapeamento CPV↔CATMAT (moat)](specs/061-mapeamento-cpv-catmat.md) | 2 | Pro+ | 📋 não iniciado |
| 070 | [Buscas salvas, watchlists e prazos](specs/070-buscas-salvas-watchlists.md) | 2 | Starter+ | 📋 não iniciado |
| 071 | [Integrações Slack/Teams](specs/071-integracoes-slack-teams.md) | 2 | Pro+ | 📋 não iniciado |
| 080 | [Award intelligence e benchmark de preços](specs/080-award-intelligence.md) | 2–3 | Pro/Agency | 📋 não iniciado |
| 081 | [Renewal radar (expiração de contratos)](specs/081-renewal-radar.md) | 3 | Agency | 📋 não iniciado |
| 090 | [Monitor regulatório do acordo](specs/090-monitor-regulatorio.md) | 1 (lead magnet) | Free+ | 📋 não iniciado |
| 091 | [Guia de elegibilidade documental](specs/091-guia-elegibilidade-documental.md) | 2 | Pro+ | 📋 não iniciado |
| 100 | [Agency: multi-cliente e API pública](specs/100-agency-multicliente-api.md) | 3 | Agency | 📋 não iniciado |
| 110 | [Expansão Mercosul (PY/AR/UY)](specs/110-expansao-mercosul.md) | 3 | todos | 📋 não iniciado |

Valores de Status: `📋 não iniciado` · `🚧 em andamento` · `✅ feito` · `⏸️ pausado`.

## Agentes

Subagentes em `.claude/agents/` (formato Markdown + frontmatter YAML; gerenciáveis via `/agents`). O Claude Code delega automaticamente pela `description`, ou invoque explicitamente: `Use o subagente data-pipeline-engineer para implementar a spec 011`.

| Agente | Responsabilidade | Specs principais |
|---|---|---|
| `data-pipeline-engineer` | Ingestão Dagster, APIs PNCP/TED, dedup, backfill | 010, 011, 080 (ingestão), 110 |
| `nlp-llm-engineer` | Prompts, resumos, embeddings, CPV↔CATMAT, custo de LLM | 020, 060, 061 |
| `backend-engineer` | Schema/RLS Postgres, auth self-hosted, billing, alertas, API | 021, 030, 040, 070, 071, 100 |
| `frontend-engineer` | Next.js, i18n, UI das funcionalidades | 050 + UI das demais |
| `procurement-domain-reviewer` | Revisão de domínio (somente leitura) | transversal |
| `qa-data-quality` | Testes, critérios de aceite, sanidade de dados | transversal |
| `devops-engineer` | Hetzner, Docker, CI, monitoramento, backups | infra |

## Domínio: armadilhas críticas (memorize)

- **PNCP modalidades:** `codigoModalidadeContratacao=6` é **Pregão Eletrônico**; `8` é **Dispensa de Licitação**. Há scrapers públicos errados usando 8 como pregão. A API aceita **um código por chamada** → iterar pelos 13 códigos e deduplicar por `numeroControlePNCP`.
- **PNCP datas:** `dataInicial`/`dataFinal` no formato `AAAAMMDD`.
- **PNCP valores:** `valorTotalEstimado = 0` frequentemente significa **orçamento sigiloso** (`orcamentoSigiloso=true`), não "grátis". Tratar como "valor não revelado".
- **PNCP rate limit e paginação (verificado 12/06/2026 em chamadas reais):** `tamanhoPagina` máximo real é **50** (não 500 — a API rejeita >50 com HTTP 400; valor 500 retorna resposta vazia silenciosa). Sem rate limit documentado, mas o WAF (F5) bloqueia rajadas com HTML 200 "Request Rejected" → máx. 1 req/s, detectar resposta HTML como condição de backoff. `orcamentoSigilosoCodigo` só existe no endpoint de DETALHE (`/v1/orgaos/{cnpj}/compras/{ano}/{seq}`), não na lista; na lista, `valorTotalEstimado=0.0` ≈ sigiloso. Campos ME/EPP **não existem** na API — detecção só via parsing do edital.
- **TED:** `POST /v3/notices/search` é acessível anonimamente; chave de API (EU Login) só para serviços de submissão/validação. Bulk XML diário/mensal sem login serve de backfill.
- **eForms vs legado:** avisos TED coexistem nos dois schemas (Reg. 2019/1780 e 2015/1986) — o parser precisa tratar ambos.
- **Thresholds do acordo (Brasil) — VERIFICADOS em 12/06/2026 no OJ L 2026/184 (CELEX 22026A00184), Anexo 12-C:** governo central: **SDR 216.000** (bens/serviços, anos 1–7) → SDR 130.000 (8º ano+); **SDR 8.000.000** (obras) → SDR 5.000.000 (8º ano+). Sub-central: SDR 216.000 / 8.000.000 **sem convergência**. ATENÇÃO: os valores anteriores (~SDR 330 mil) estavam ERRADOS. A UE **não cobre entidades sub-centrais** para o Brasil (Apêndice 12-A-2 condicional). Conversão SDR→moeda: regra do **Annex 12-N** — média FMI de 2 anos com corte em 1/out, valor fixado por ano-calendário (NÃO é taxa diária). Carve-outs: SUS, alimentação escolar/agricultura familiar. Marco temporal da convergência ("entry into force" sob aplicação provisória) é juridicamente ambíguo → configurável, flag `check` perto da virada.
- **Thresholds UE 2026–27:** €140.000 (governo central), €216.000 (subcentral), €5.404.000 (obras) — Regulamentos Delegados (UE) 2025/2150-2152.
- **Margem de preferência e set-aside:** o Brasil mantém margens de preferência a produtos nacionais e set-asides de até 25% para ME/EPP domésticas mesmo em compras cobertas — refletir nos flags informativos (spec 021).
- **Risco TJUE:** referência de 21/01/2026 pode suspender/atrasar o acordo (~16–24 meses). O produto deve gerar valor mesmo sem o acordo (PNCP↔TED já são úteis isoladamente); o monitor regulatório (spec 090) é o hedge.

## Variáveis de ambiente (nomes canônicos)

```
DATABASE_URL                  # Postgres self-hosted (VPS Hetzner, UE)
AUTH_SECRET                   # segredo de sessão/tokens da lib de auth (spec 040)
GOOGLE_OAUTH_CLIENT_ID / GOOGLE_OAUTH_CLIENT_SECRET
OPENROUTER_API_KEY
LLM_MODEL                     # deepseek/deepseek-v4-pro (slug verificado em 12/06/2026)
LLM_MODEL_FALLBACK            # deepseek/deepseek-v4-flash (verificado em 12/06/2026)
DEEPL_API_KEY                 # fallback de tradução literal (Text API)
STRIPE_SECRET_KEY / STRIPE_WEBHOOK_SECRET
EMAIL_PROVIDER_API_KEY        # após decisão do provedor (spec 030)
TED_API_KEY                   # opcional; busca é anônima
EMBEDDINGS_ENDPOINT           # serviço de embeddings self-hosted
```

Nunca commitar valores. `.env.example` mantido em sincronia.

## Comandos (alvo — criar no scaffolding da spec 000)

```
pnpm dev            # app web local
pnpm test           # vitest
pnpm lint && pnpm typecheck
uv run dagster dev  # pipelines local
uv run pytest       # testes Python
pnpm db:migrate     # aplicar migrações (ferramenta definida na spec 000)
```

## Definição de pronto

- Critérios de aceite da spec atendidos e demonstráveis.
- Testes passando (`pnpm test` / `uv run pytest`); lint e typecheck limpos.
- Itens `⚠️ VERIFICAR` da spec resolvidos ou explicitamente adiados com justificativa na spec.
- Índice de specs atualizado.
- Sem segredos, sem dados pessoais em logs, atribuição de fontes preservada.

## Fontes de verdade

Os três relatórios de pesquisa que fundamentam este projeto (copiar para `docs/research/`):
1. *Roadmap de Implementação (0–18 meses)* — fases, APIs, custos, pricing.
2. *Inteligência Competitiva: cinco incumbentes* — o que construir/não construir, packaging.
3. *Oportunidades de Legaltech no Acordo UE-Mercosul* — ranking de oportunidades e riscos.

Em conflito entre uma spec e os relatórios, a spec vence (é mais recente); registrar a divergência na spec.


## Agents

Crie agents usando o modelo opus para tarefas mais complexas e sonnet para tarefas mais simples

## Armazenamento

Salve o banco em um docker postgres no volume externo montado nessa máquina
