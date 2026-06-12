# Spec 080 — Award intelligence e benchmark de preços cross-market

**Fase:** 2–3 · **Prioridade:** P1 (produto-núcleo dos tiers altos) · **Tier:** Pro (benchmark) / Agency (relatórios) · **Depende de:** 000, 010, 011, 061 · **Status:** 📋 não iniciado

## Contexto

É o que Stotles e Mercell cobram caro (award/buyer intelligence) e o que os brasileiros chamam de "banco de preços" — reposicionado como **benchmark entre mercados**: "o item X custa Y no Brasil vs. Z na média UE", possível só com a camada CPV↔CATMAT (spec 061). Nenhum incumbente faz. Justifica o premium do Pro/Agency.

## Requisitos funcionais

1. **Ingestão de awards — TED:** Contract Award Notices já entram pela spec 010; parsear vencedor(es), valor adjudicado, duração do contrato (alimenta a spec 081) → tabela `awards`.
2. **Ingestão de awards — PNCP:** `valorTotalHomologado` no próprio registro + endpoints de **resultados/atas/contratos** do ciclo de vida. ⚠️ VERIFICAR no Swagger os paths exatos desses endpoints (o ciclo é fragmentado e sem OCID; o manual oficial é a fonte). Vincular ao tender por `numeroControlePNCP`/(cnpj, ano, sequencial).
3. **Resolução de entidades de vencedores:** BR → CNPJ normalizado (chave forte). UE → identificador do eForms quando presente + normalização de nome (case, sufixos societários, acentos) com tabela `entities` (id canônico, nomes alternativos, país). Conservador: na dúvida, **não** fundir entidades.
4. **Benchmark de preços:** agregações por categoria mapeada (apenas mapeamentos **curados** da spec 061) × país × período: mediana, p25–p75, n. Regras de honestidade: exibir só com `n ≥ 5`; sempre mostrar a moeda original + conversão datada; disclaimer fixo de comparabilidade (especificações, escopo e impostos variam — é referência, não tabela de preços).
5. **Perfil de comprador enriquecido** (estende spec 070): histórico de awards, vencedores recorrentes, valores por ano, **sinais de participação estrangeira** (vencedor com país ≠ país do comprador) — embrião do "observatório de participação transfronteiriça".
6. **Win-rate analytics (Agency):** para empresas seguidas, awards ganhos / categoria / comprador ao longo do tempo.
7. **Relatórios de market-entry (Agency):** export PDF/HTML por categoria+país: tamanho observado (soma de awards), top compradores, top vencedores, sazonalidade, thresholds aplicáveis. Gerado de template + dados (LLM só para o texto corrido descritivo, com números vindos exclusivamente das queries — nunca gerados pelo modelo).

## Critérios de aceite

1. ≥6 meses de CANs do TED e o histórico disponível do PNCP ingeridos; taxa de vínculo award↔tender reportada por fonte (meta: medir e documentar; investigar se <70% no TED).
2. Resolução de entidades: teste com 50 vencedores BR (CNPJ) e 50 UE; zero fusões erradas na amostra revisada (falsos negativos são aceitáveis).
3. Benchmark de uma categoria-piloto (ex.: equipamentos de TI) exibe medianas BR vs UE com n, intervalos e disclaimers; `procurement-domain-reviewer` aprova a apresentação.
4. Nenhum número em relatório gerado provém do LLM (teste: relatório com dados zerados não inventa valores).
5. Sinal de "vencedor estrangeiro" funciona num caso real conhecido (procurar exemplos pós-acordo no PNCP).

## Riscos / verificar antes de codar

- ⚠️ VERIFICAR (bloqueante p/ PNCP): endpoints e schema de resultados/atas/contratos no manual/Swagger oficial.
- Qualidade dos dados de award no TED é heterogênea (valores ausentes, múltiplos lotes): modelar lotes desde o início (award pode ter n lotes/vencedores).
- Comparabilidade de preços é o maior risco reputacional do produto: as regras de honestidade do item 4 não são opcionais.
