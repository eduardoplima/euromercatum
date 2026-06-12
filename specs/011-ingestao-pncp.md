# Spec 011 — Ingestão PNCP (Portal Nacional de Contratações Públicas)

**Fase:** 1 (MVP) · **Prioridade:** P0 · **Tier:** todos · **Depende de:** 000 · **Status:** 📋 não iniciado

## Contexto

O PNCP (Lei 14.133/2021) é o portal obrigatório de todas as contratações públicas brasileiras desde jan/2024 — mais de 1 milhão de compras e R$ 1 trilhão homologados em 2025 (MGI). É a fonte da direção **UE→Brasil**. A API de consulta é pública e sem autenticação, mas tem quirks documentados que esta spec codifica como regras.

## Detalhes técnicos verificados

- Base: `https://pncp.gov.br/api/consulta` · Swagger: `https://pncp.gov.br/api/consulta/swagger-ui/index.html`. Consultas **sem login** (JWT só nas APIs de manutenção/inserção).
- Endpoint-chave: `GET /v1/contratacoes/publicacao` com obrigatórios `dataInicial`, `dataFinal` (**AAAAMMDD**), `codigoModalidadeContratacao` e `pagina`. `tamanhoPagina` padrão 50, **máximo 50** (⚠️ era 500 na spec original — ver correção abaixo).

> **Corrigido em 12/06/2026:** `tamanhoPagina` máximo real é **50**, não 500. A API retorna HTTP 400 "Tamanho de página inválido" para valores >50; valor 500 retornava resposta vazia silenciosa. Implicação de volume: modalidade 6 ≈ 1.653 registros/dia = 34 páginas; modalidade 8 ≈ 2.874/dia = 58 páginas — ver Resoluções.
- Envelope: `data[]`, `totalRegistros`, `totalPaginas`, `numeroPagina`, `paginasRestantes`, `empty`.
- Campos: `numeroControlePNCP`, `objetoCompra`, `modalidadeId`/`modalidadeNome`, `valorTotalEstimado` (decimal 4 casas; **0 quando `orcamentoSigiloso=true`**), `valorTotalHomologado`, `dataAberturaProposta`, `dataEncerramentoProposta`, `orgaoEntidade{cnpj,razaoSocial,poderId,esferaId}`, `unidadeOrgao{municipioNome,ufSigla}`, `sequencialCompra`.
- **Modalidades (uma por chamada!):** 1 Leilão Eletrônico · 2 Diálogo Competitivo · 3 Concurso · 4 Concorrência Eletrônica · 5 Concorrência Presencial · **6 Pregão Eletrônico** · 7 Pregão Presencial · **8 Dispensa** · 9 Inexigibilidade · 10 Manifestação de Interesse · 11 Pré-qualificação · 12 Credenciamento · 13 Leilão Presencial. ⚠️ Scrapers públicos confundem 8 com pregão — **8 é Dispensa**.
- Anexos: `GET /v1/orgaos/{cnpj}/compras/{ano}/{sequencial}/arquivos[/{sequencialDocumento}]` (host `pncp.gov.br/pncp-api/...`); `tipoDocumento` 2=Edital, 4=Termo de Referência, 6=Projeto Básico.
- **Sem rate limit numérico oficial publicado** (não verificado) → comportamento educado obrigatório.
- Ciclo de vida fragmentado (edital→atas→contratos→empenhos em endpoints distintos; sem OCID) — resultados/atas ficam para a spec 080.

## Requisitos funcionais

1. **Job diário** `pncp_daily_ingest`: para a janela (último cursor → hoje), iterar pelos **13 códigos de modalidade**, paginar com `tamanhoPagina=50` (máximo real verificado), **deduplicar por `numeroControlePNCP`** (um mesmo processo pode reaparecer), upsert idempotente.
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

- ✅ RESOLVIDO (12/06/2026): nomes exatos de parâmetros/campos — verificados via OpenAPI spec ao vivo; ver seção Resoluções.
- ✅ RESOLVIDO (12/06/2026): comportamento sob carga — WAF F5 bloqueia rajadas; ver Resoluções (rate limit conservador: 1 req/s).
- ✅ RESOLVIDO (12/06/2026): campos ME/EPP — **não existem na API** (lista nem detalhe); detecção vai para parsing do edital com Docling.
- Risco de qualidade: municípios menores subrepresentados e dados irregulares (achados Transparência Brasil 2024) — não prometer completude; o app comunica cobertura honestamente.

## Resoluções de verificação (12/06/2026)

Verificado via OpenAPI spec ao vivo (`https://pncp.gov.br/api/consulta/v3/api-docs`) + chamadas reais em 12/06/2026.

### CORREÇÃO CRÍTICA: tamanhoPagina máximo real = 50

- **Era:** máximo 500 (texto original da spec).
- **Verificado:** máximo **50**. A API retorna HTTP 400 "Tamanho de página inválido" para valores >50; valor 500 retornava resposta vazia silenciosa sem erro.
- **Impacto no volume:** modalidade 6 ≈ 1.653 registros/dia = 34 páginas; modalidade 8 ≈ 2.874/dia = 58 páginas.
- **Item:** ⚠️ VERIFICAR `tamanhoPagina` → ✅ RESOLVIDO (12/06/2026)

### Endpoint confirmado

`GET https://pncp.gov.br/api/consulta/v1/contratacoes/publicacao`

Parâmetros obrigatórios: `dataInicial` (yyyyMMdd), `dataFinal` (yyyyMMdd), `codigoModalidadeContratacao` (um por chamada), `pagina` (≥1), `tamanhoPagina` (10–50).

Resposta: `totalRegistros`, `totalPaginas`, `paginasRestantes`, `empty`, `data[]`.

### 13 modalidades confirmadas

Verificadas por chamadas reais: 1 Leilão Eletrônico · 2 Diálogo Competitivo · 3 Concurso · 4 Concorrência Eletrônica · 5 Concorrência Presencial · **6 Pregão Eletrônico** · 7 Pregão Presencial · **8 Dispensa** · 9 Inexigibilidade · 10 Manifestação de Interesse · 11 Pré-qualificação · 12 Credenciamento · 13 Leilão Presencial.

### Campos da resposta de lista (verificados)

`numeroControlePNCP` (chave de dedup), `valorTotalEstimado`, `valorTotalHomologado`, `objetoCompra`, `dataPublicacaoPncp`, `dataAberturaProposta` (nullable), `dataEncerramentoProposta` (nullable), `orgaoEntidade{cnpj, razaoSocial, poderId, esferaId}`, `unidadeOrgao{ufSigla, municipioNome, codigoIbge}`, `modalidadeId`/`modalidadeNome`, `situacaoCompraId`/`situacaoCompraNome`, `srp`, `amparoLegal`, `linkSistemaOrigem`.

### Campo orcamentoSigiloso

`orcamentoSigilosoCodigo` (1=sem sigilo, 2=parcial, 3=total) **só existe no endpoint de DETALHE** — `GET /v1/orgaos/{cnpj}/compras/{ano}/{sequencial}`. Não está na lista.

Na lista, `valorTotalEstimado=0.0` correlacionou com código 3 em todos os testes. Estratégia conservadora: lista com 0.0 → `value_is_secret=true`; chamar detalhe apenas para tenders elegíveis (evitar custo de requisições extras em massa).

### Campos ME/EPP

**Não existem na API** (confirmado em lista e detalhe). Detecção de set-aside exclusivamente via parsing do texto do edital com Docling.
- **Item:** ⚠️ VERIFICAR campos ME/EPP → ✅ RESOLVIDO (12/06/2026)

### Documentos do edital

Host/path distintos do Swagger de consulta:
- Lista: `GET https://pncp.gov.br/pncp-api/v1/orgaos/{cnpj}/compras/{ano}/{sequencial}/arquivos`
- Download: `/{sequencialDocumento}` (ZIP)

URLs no payload têm portas dinâmicas de load balancer → sempre usar path canônico em `pncp.gov.br:443`.
`tipoDocumentoId` 2 = Edital (confirmado).

### Rate limit e comportamento WAF

Não documentado. O WAF F5 bloqueia rajadas (~7 req com 1s de intervalo) com HTML 200 "Request Rejected" — **não é um 429**. Detectar resposta HTML no content-type ou no body como sinal de throttling; backoff ~5s recupera.

Conservador para o pipeline: **1 req/s**, detectar HTML como backoff.
- **Item:** ⚠️ VERIFICAR comportamento sob carga → ✅ RESOLVIDO (12/06/2026)

### Endpoints futuros úteis (não implementar no MVP)

- `/v1/contratacoes/atualizacao` — feed de delta (alterações).
- `/v1/contratos` — contratos assinados (spec 080).
- `/v1/atas` — atas de registro de preços (spec 080).

### Fontes
- OpenAPI spec ao vivo: `https://pncp.gov.br/api/consulta/v3/api-docs`
- Chamadas reais em 12/06/2026
- **Confiança:** alta
