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

- ⚠️ VERIFICAR no Swagger: sintaxe exata da expert query para "publication date = X AND notice type IN (...)" e os nomes de campos retornáveis (a doc oficial é a fonte; não confiar em exemplos de blog).
- ⚠️ VERIFICAR: limites de paginação/tamanho de resposta do `/v3/notices/search` e rate limits publicados; calibrar backoff.
- ⚠️ VERIFICAR: no eForms, campo(s) corretos para valor estimado e para o prazo de submissão (há mais de um conceito de data) — validar com 20 avisos reais contra a página pública do TED antes de fixar o mapeamento.
