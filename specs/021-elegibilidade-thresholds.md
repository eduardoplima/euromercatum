# Spec 021 — Elegibilidade por thresholds do Acordo UE-Mercosul

**Fase:** 1 (MVP) · **Prioridade:** P0 · **Tier:** todos · **Depende de:** 000, 011 · **Status:** 📋 não iniciado

## Contexto

O diferencial imediato sobre qualquer alerta genérico: marcar cada tender como **coberto ou não pelo capítulo de compras do acordo**. Para o europeu, isso responde "tenho tratamento nacional neste pregão brasileiro?"; para o brasileiro na UE, o TED já é, por construção, acima dos thresholds europeus.

## Base de domínio (verificada nos relatórios; confirmar no texto vinculante)

- **Brasil — thresholds iniciais:** ~€265.000 (bens/serviços) e ~€10 milhões (obras); em SDR: 330 mil / 8 milhões. Convergem após 7 anos completos para ~€160.000 / €6 milhões.
- **Carve-outs do Brasil:** exclui compras do sistema de saúde pública e de programas de alimentação/nutrição.
- **Reservas do Brasil mesmo em compras cobertas:** margens de preferência a bens/serviços nacionais (legislação federal) e **set-asides de até 25% para ME/EPP domésticas**.
- **Entidades cobertas:** nível federal central e, em certos casos, subcentral e estatais (anexos de cobertura do acordo definem a lista).
- **UE 2026–27 (contexto, já refletido no TED):** €140.000 central, €216.000 subcentral, €5.404.000 obras (Regs. Delegados (UE) 2025/2150-2152).
- **Vigência:** iTA em aplicação provisória desde 01/05/2026 (OJ L 2026/868); referência ao TJUE pendente (ver spec 090).

## Requisitos funcionais

1. **Classificador determinístico** (função pura, sem LLM) que atribui `tenders.agreement_flag`:
   - `covered` — valor ≥ threshold aplicável E entidade/objeto não excluídos pelos anexos;
   - `below_threshold` — valor conhecido < threshold;
   - `excluded` — carve-out identificável (saúde pública/alimentação) ou entidade fora da cobertura;
   - `check` — valor sigiloso/ausente, entidade de cobertura incerta, ou obras vs. bens indeterminável.
   Na dúvida, **sempre `check`** — falso "covered" é pior que pedir verificação.
2. **Distinção bens/serviços vs. obras:** heurística inicial por modalidade + palavras-chave no objeto (`obra`, `engenharia`, `construção`…); casos ambíguos → `check`. Evoluir com CATMAT/CATSER quando a spec 061 existir.
3. **Tabela de thresholds versionada** (`agreement_thresholds`): valores em SDR (unidade primária do acordo) + datas de vigência das fases de convergência. Nunca hardcodar valores no código.
4. **Conversão cambial:** tabela `fx_rates` (par, taxa, data, fonte) atualizada por job diário; comparação threshold↔valor do tender feita em moeda comum com a taxa do dia da publicação. Fonte de SDR e de EUR/BRL: ⚠️ VERIFICAR (candidatas: FMI para SDR; BCE/BACEN para EUR/BRL) — registrar a escolha aqui.
5. **Flags informativos adicionais** (campos booleanos/anotações no tender, exibidos na UI com tom informativo):
   - `preference_margin_possible` — compra coberta onde margem de preferência nacional pode se aplicar;
   - `sme_setaside` — exclusividade/cota ME/EPP detectada (campo da API se existir — ver ⚠️ na spec 011 — senão, regex/parsing do edital).
6. **Disclaimer obrigatório** junto a qualquer flag na UI: classificação informativa, baseada nos anexos do acordo; verificar o edital e o texto oficial (OJ). Texto final revisado pelo `procurement-domain-reviewer`.

## Critérios de aceite

1. Suite de testes com ≥30 casos sintéticos cobrindo: acima/abaixo do threshold em BRL e EUR, sigiloso, carve-out de saúde, obras vs. bens, datas antes/depois de uma virada de fase de convergência.
2. 50 tenders PNCP reais classificados; amostra de 15 revisada pelo `procurement-domain-reviewer` com zero `covered` indevidos (falsos `check` são aceitáveis).
3. Mudar um threshold na tabela (sem deploy de código) reclassifica corretamente novos tenders.
4. Job de FX roda diariamente e a ausência de taxa do dia degrada para a última disponível com flag de "taxa defasada".

## Riscos / verificar antes de codar

- ⚠️ VERIFICAR (bloqueante para `covered` em produção): valores exatos em SDR e a lista de entidades cobertas/excluídas **no anexo do acordo publicado no Jornal Oficial da UE** — os €265k/€10M dos relatórios são aproximações de fontes jurídicas secundárias. Até lá, o produto pode operar só com `check`/`below_threshold` honestos.
- ⚠️ VERIFICAR: regra exata de qual data/taxa cambial o acordo manda usar para comparação com thresholds em SDR (se especificada).
- Risco regulatório: decisão negativa do TJUE pode encerrar a aplicação provisória → o flag vira "cobertura prevista pelo acordo (suspenso)"; manter essa string de estado prevista desde já.
