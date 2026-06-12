# Spec 011 — Ingestão PNCP (Portal Nacional de Contratações Públicas)

**Fase:** 1 (MVP) · **Prioridade:** P0 · **Tier:** todos · **Depende de:** 000 · **Status:** 📋 não iniciado

## Contexto

O PNCP (Lei 14.133/2021) é o portal obrigatório de todas as contratações públicas brasileiras desde jan/2024 — mais de 1 milhão de compras e R$ 1 trilhão homologados em 2025 (MGI). É a fonte da direção **UE→Brasil**. A API de consulta é pública e sem autenticação, mas tem quirks documentados que esta spec codifica como regras.

## Detalhes técnicos verificados

- Base: `https://pncp.gov.br/api/consulta` · Swagger: `https://pncp.gov.br/api/consulta/swagger-ui/index.html`. Consultas **sem login** (JWT só nas APIs de manutenção/inserção).
- Endpoint-chave: `GET /v1/contratacoes/publicacao` com obrigatórios `dataInicial`, `dataFinal` (**AAAAMMDD**), `codigoModalidadeContratacao` e `pagina`. `tamanhoPagina` padrão 50, **máximo 500**.
- Envelope: `data[]`, `totalRegistros`, `totalPaginas`, `numeroPagina`, `paginasRestantes`, `empty`.
- Campos: `numeroControlePNCP`, `objetoCompra`, `modalidadeId`/`modalidadeNome`, `valorTotalEstimado` (decimal 4 casas; **0 quando `orcamentoSigiloso=true`**), `valorTotalHomologado`, `dataAberturaProposta`, `dataEncerramentoProposta`, `orgaoEntidade{cnpj,razaoSocial,poderId,esferaId}`, `unidadeOrgao{municipioNome,ufSigla}`, `sequencialCompra`.
- **Modalidades (uma por chamada!):** 1 Leilão Eletrônico · 2 Diálogo Competitivo · 3 Concurso · 4 Concorrência Eletrônica · 5 Concorrência Presencial · **6 Pregão Eletrônico** · 7 Pregão Presencial · **8 Dispensa** · 9 Inexigibilidade · 10 Manifestação de Interesse · 11 Pré-qualificação · 12 Credenciamento · 13 Leilão Presencial. ⚠️ Scrapers públicos confundem 8 com pregão — **8 é Dispensa**.
- Anexos: `GET /v1/orgaos/{cnpj}/compras/{ano}/{sequencial}/arquivos[/{sequencialDocumento}]` (host `pncp.gov.br/pncp-api/...`); `tipoDocumento` 2=Edital, 4=Termo de Referência, 6=Projeto Básico.
- **Sem rate limit numérico oficial publicado** (não verificado) → comportamento educado obrigatório.
- Ciclo de vida fragmentado (edital→atas→contratos→empenhos em endpoints distintos; sem OCID) — resultados/atas ficam para a spec 080.

## Requisitos funcionais

1. **Job diário** `pncp_daily_ingest`: para a janela (último cursor → hoje), iterar pelos **13 códigos de modalidade**, paginar com `tamanhoPagina=500`, **deduplicar por `numeroControlePNCP`** (um mesmo processo pode reaparecer), upsert idempotente.
2. **No MVP, ingerir apenas modalidades 4 e 6** (Concorrência Eletrônica e Pregão Eletrônico) — são as relevantes ao acordo; manter o loop genérico parametrizável para ligar as demais depois.
3. **Tratamento de valor:** `valorTotalEstimado=0` → `value_is_secret=true`, `value_amount=null`; o flag de elegibilidade (spec 021) recebe `'check'` nesses casos, nunca `'below_threshold'`.
4. **Conduta de rede:** máx. N requisições concorrentes (configurável, padrão 2), backoff exponencial com jitter em 429/5xx/timeouts, User-Agent identificável com e-mail de contato.
5. **Anexos (subfase, ainda fase 1):** para tenders com `agreement_flag='covered'`, registrar os anexos em `tender_documents`; baixar e extrair texto do Edital (tipo 2) com **Docling** (OCR para escaneados). Texto extraído alimenta a sumarização (spec 020).
6. **Observabilidade:** mesma tabela `ingest_runs` da spec 010; alerta se volume diário < 30% da média móvel ou se uma modalidade retornar erro sistemático.

## Critérios de aceite

1. Job de um dia popula `tenders` com registros reais das modalidades 4 e 6, sem duplicatas de `numeroControlePNCP`.
2. Registro com orçamento sigiloso aparece com `value_is_secret=true` e nunca é classificado como abaixo do threshold.
3. Re-execução é idempotente (zero novas linhas na segunda passada do mesmo dia).
4. Teste unitário do paginador cobre: última página (`paginasRestantes=0`), página vazia (`empty=true`) e mudança de `totalPaginas` entre chamadas.
5. Download + extração de texto de 1 edital real (PDF) funciona ponta a ponta e o texto fica disponível para a spec 020.

## Riscos / verificar antes de codar

- ⚠️ VERIFICAR no Swagger: nomes exatos de todos os parâmetros/campos antes de escrever o client (gerar client a partir do OpenAPI se viável).
- ⚠️ VERIFICAR: comportamento real da API sob carga (latência, erros) num teste controlado de 1 hora antes de fixar a concorrência padrão.
- ⚠️ VERIFICAR: existência de campos na resposta indicando exclusividade ME/EPP ou margem de preferência (afeta a spec 021; se ausentes, a detecção vai para o parsing do edital).
- Risco de qualidade: municípios menores subrepresentados e dados irregulares (achados Transparência Brasil 2024) — não prometer completude; o app comunica cobertura honestamente.
