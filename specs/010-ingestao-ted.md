# Spec 010 — Ingestão TED (Tenders Electronic Daily)

**Fase:** 1 (MVP) · **Prioridade:** P0 · **Tier:** todos · **Depende de:** 000 · **Status:** 📋 não iniciado

## Contexto

O TED publica ~2.600 novos avisos por dia útil em 24 línguas, cobrindo compras acima dos thresholds UE. É a fonte da direção **Mercosul→UE** (empresas BR/AR monitorando a UE) — a primeira a lançar, por ter API limpa, dados estruturados (eForms) e licença CC BY 4.0 de reuso comercial.

## Objetivo

Asset Dagster que ingere diariamente os avisos do TED relevantes ao produto, normaliza para `UnifiedTender` e persiste com dedup idempotente.

## Detalhes técnicos verificados

- Domínio único: `api.ted.europa.eu`; estrutura `https://api.ted.europa.eu/{api-version}/{resource}/{action}`; Swagger em `api.ted.europa.eu/swagger`.
- **Search:** `POST /v3/notices/search` — acessível **anonimamente**, com sintaxe de "expert query". Chave de API (TED Developer Portal, via EU Login) só é exigida para serviços de submissão/validação.
- **Download de avisos:** `https://ted.europa.eu/{lang}/notice/{publication-number}/{format}` — formatos XML, HTML, PDF.
- **Bulk:** pacotes diários e mensais em XML, sem login → usar como **backfill** e fallback.
- **Schemas:** eForms (Reg. (UE) 2019/1780, desde 14/11/2022) coexistindo com o schema legado (Reg. (UE) 2015/1986) — o parser trata ambos; priorizar eForms.
- **Licença:** reuso comercial permitido; conteúdo editorial CC BY 4.0 → manter atribuição em todo display.

## Requisitos funcionais

1. **Job diário** `ted_daily_ingest`: busca avisos publicados desde o último cursor (data de publicação), tipos *Contract Notice* e *Contract Award Notice* (CAN alimenta a spec 080); *PIN* fica para fase 2.
2. **Filtro de escopo no MVP:** não filtrar por CPV na ingestão (perfis de cliente filtram depois); filtrar apenas por tipo de aviso. Armazenar CPV(s), NUTS, país do comprador, deadline, valor estimado quando presente.
3. **Normalização:** mapear campos eForms → `UnifiedTender` (`source='TED'`, `source_id=publication number`); guardar XML/JSON bruto em `raw`.
4. **Idempotência:** upsert por (source, source_id); re-execução do mesmo dia não duplica nem corrompe.
5. **Backfill:** comando paramétrico que ingere um intervalo de datas via pacotes bulk XML.
6. **Observabilidade:** métricas por execução (avisos buscados, novos, atualizados, erros) gravadas em tabela `ingest_runs`; alerta (log/notificação) se contagem diária < 30% da média móvel de 7 dias.

## Critérios de aceite

1. Rodar o job para "ontem" popula `tenders` com avisos reais; campos `deadline_at`, `cpv_codes`, `buyer_country` preenchidos para ≥90% dos Contract Notices ingeridos (medir; investigar o restante).
2. Rodar duas vezes seguidas produz zero novas linhas na segunda execução.
3. Backfill de 7 dias via bulk funciona e reconcilia com a API (amostragem).
4. Teste de parser cobre 1 fixture eForms e 1 fixture legado.
5. Atribuição CC BY 4.0 presente nos metadados expostos ao app (campo/constante reutilizável).

## Riscos / verificar antes de codar

- ✅ RESOLVIDO (12/06/2026): sintaxe da expert query, campos retornáveis, limites de paginação, rate limits — ver seção Resoluções.
- ✅ RESOLVIDO (12/06/2026): campos eForms para valor estimado e prazo de submissão — mapeamento completo na seção Resoluções.

## Resoluções de verificação (12/06/2026)

### Campos da Search API v3 (`POST https://api.ted.europa.eu/v3/notices/search`)

Verificado por chamadas anônimas reais à API em 12/06/2026 + docs.ted.europa.eu.

**Deadline de propostas:**
- eForms: `deadline-receipt-tender-date-lot` + `deadline-receipt-tender-time-lot` (arrays por lote, ISO 8601 com timezone).
- Legado: `DT` (datetime completo).
- **ARMADILHA crítica:** `deadline-date-lot` e `deadline` **NÃO** são prazos de proposta — correspondem a `cac:AdditionalInformationRequestPeriod` (pedido de informações adicionais). Usar os campos acima; `deadline_at = null` quando ambos ausentes.
- **Item:** ⚠️ VERIFICAR campo correto de deadline → ✅ RESOLVIDO (12/06/2026)

**Tipo de procedimento:**
- Campo: `procedure-type` (cobre ambos os schemas; valores: `open`, `restricted`, `negotiated-with-prior-pub`, `comp-dialogue`, `innovation`…).
- **Item:** ⚠️ VERIFICAR campo correto de procedure_type → ✅ RESOLVIDO (12/06/2026)

**Valor estimado:**
- eForms: `estimated-value-proc` + `estimated-value-cur-proc` (decimal string); por lote: `estimated-value-lot`.
- Legado: `TV` + `TV_CUR` (inteiro arredondado → normalizar para `Decimal`).
- **Item:** ⚠️ VERIFICAR campo correto de valor estimado → ✅ RESOLVIDO (12/06/2026)

**Comprador:**
- `buyer-name` (dict multilingual, chaves ISO 639-3, ex. `{"eng": [...]}`).
- `buyer-country` (ISO 3166-1 alpha-3 → converter para alpha-2 para `buyer_country char(2)` no modelo).

**CPV:**
- `classification-cpv` (array, pode ter duplicatas entre lotes → dedup).
- Granular por lote (eForms): `BT-262-Lot` / `BT-263-Lot`.

**Publicação e identificação:**
- `publication-date`; chave natural: `publication-number` (formato `{n}-{ano}`).
- `notice-type` (ex.: `cn-standard`, `can-standard`, `cn-social`, `can-social`, `can-desg`, `can-modif`…); `form-type`.
- `notice-identifier` (UUID, só eForms).

### Sintaxe da expert query

Confirmada por chamadas reais. Operadores: `AND OR NOT = ~ IN (v1 v2) > >= < <=`; range: `campo = (X <> Y)`; datas em `AAAAMMDD`.

Exemplo validado (retornou 3.529 avisos em 11/06/2026):
```
publication-date=20260611 AND notice-type IN (cn-standard cn-social can-standard can-social can-desg can-modif)
```

### Paginação

- `limit` máximo: **250** (não maior).
- `paginationMode: "PAGE_NUMBER"` limitado a `page × limit ≤ 15.000`; usar **`"ITERATION"` com `iterationNextToken`** para ingestão (sem limite de registros).
- **`scope: "ALL"` obrigatório** — `ACTIVE` retorna vazio silenciosamente para datas passadas e perde CANs.
- **Item:** ⚠️ VERIFICAR limites de paginação → ✅ RESOLVIDO (12/06/2026)

### Rate limits

Não documentado formalmente para a Search API. Fair use do portal: ~700 req/min. Conservador para o pipeline: **2 req/s**, backoff exponencial com jitter, User-Agent identificável com e-mail de contato.
- **Item:** ⚠️ VERIFICAR rate limits → ✅ RESOLVIDO (12/06/2026)

### Bulk download (backfill)

- URL diária: `https://ted.europa.eu/packages/daily/YYYYNNNNN` (NNNNN = nº da edição OJ S, sequencial — **NÃO** é data diretamente).
- URL mensal: `/packages/monthly/YYYY-M`; tar.gz com XMLs individuais (nome = publication-number zero-padded), sem login.
- **Atenção:** o nº OJ S não mapeia trivialmente para data. Para backfill, **preferir a Search API em modo ITERATION com filtro `publication-date`** — mais simples e sem ambiguidade de numeração.

### Volume real medido

~3.500 avisos CN+CAN/dia (medido em 11/06/2026) → ~14 chamadas ITERATION/dia (250 por chamada).

### Fontes
- docs.ted.europa.eu (API v3 reference)
- Chamadas anônimas reais à API em 12/06/2026
- **Confiança:** alta
