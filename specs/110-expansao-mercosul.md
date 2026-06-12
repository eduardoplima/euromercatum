# Spec 110 — Expansão Mercosul: Paraguai, Argentina, Uruguai

**Fase:** 3 · **Prioridade:** P2 · **Tier:** todos · **Depende de:** 000 (padrão adapter), 010/011 como referência · **Status:** 📋 não iniciado

## Contexto

O acordo cobre os quatro países do Mercosul (acesso a compras no Paraguai previsto para seguir em ~3 anos). Expandir as fontes amplia o valor para clientes UE sem mudar o núcleo — graças ao padrão `SourceAdapter` da spec 000. Ordem por qualidade de dados: **Paraguai primeiro** (melhor API da região), depois Argentina, depois Uruguai.

## Por fonte (estado de conhecimento verificado nos relatórios)

### Paraguai — DNCP (prioridade alta)
- Padrão **OCDS (Open Contracting Data Standard)**, prefixo OCID `ocds-03ad3f`; API de serviços em tempo real + arquivos estáticos desde 2010; autenticação **OAuth (consumer key/secret → access token)**.
- Vantagem estrutural: OCDS traz o ciclo de vida amarrado por OCID (o que o PNCP não tem) → awards/contratos vêm "de graça" para as specs 080/081.
- Tarefas: adapter OCDS→`UnifiedTender` (mapeamento quase 1:1), gestão de token, backfill por arquivos estáticos, awards/contracts do release OCDS.

### Argentina — COMPR.AR / CONTRAT.AR (prioridade média)
- Dados via **datos.gob.ar** (datasets de convocatorias/adjudicaciones), catálogo SIByS, SIPRO. API menos amigável que a paraguaia.
- ⚠️ VERIFICAR: existência/estabilidade de API em tempo real vs. apenas dumps periódicos — define se o adapter é polling de API ou ingestão de datasets; medir defasagem dos dumps antes de prometer "alertas diários AR".

### Uruguai — ARCE/SICE (prioridade média-baixa)
- ⚠️ VERIFICAR: disponibilidade de API/dados abertos na fonte oficial. Sem confirmação, não estimar — investigar primeiro (spike de 1–2 dias) e registrar o achado aqui.

## Requisitos funcionais

1. Cada fonte = um `SourceAdapter` independente com: fetch incremental, normalize→`UnifiedTender` (estender o enum `tender_source`), dedup pela chave natural da fonte, testes com fixtures reais, entrada em `ingest_runs`.
2. Vocabulário: mapear o sistema de classificação de cada fonte (OCDS usa esquemas declarados; SIByS na AR) para a camada da spec 061 — no mínimo, registrar o esquema bruto para mapeamento posterior.
3. Thresholds: estender a tabela da spec 021 com os valores do acordo por país (⚠️ VERIFICAR nos anexos por país; o acesso ao Paraguai tem carência de ~3 anos — refletir no flag).
4. Idiomas: tudo em espanhol → resumos `pt`/`en` pelo pipeline da spec 020 sem mudança estrutural (validar qualidade com 10 amostras por fonte).
5. UI: filtros de país passam a incluir PY/AR/UY; comunicar cobertura e defasagem por fonte com honestidade (página "fontes e cobertura").

## Critérios de aceite

1. DNCP: ingestão diária + backfill 12 meses; awards OCDS populando `awards`; 10 resumos validados.
2. AR e UY: spike documentado nesta spec (API? dumps? defasagem?) **antes** de qualquer código de adapter; adapters implementados conforme o achado.
3. Nenhuma mudança necessária em `tenders`/app além do enum e dos filtros (prova de que o padrão adapter segura a expansão).
4. Página "fontes e cobertura" publicada com defasagem real medida por fonte.

## Riscos / verificar antes de codar

- ⚠️ VERIFICAR: credenciamento OAuth do DNCP (processo de obtenção das keys) e termos de uso/reuso dos dados de cada fonte (PY/AR/UY) — licença de reuso comercial precisa estar clara como no TED/PNCP antes de revender o dado.
