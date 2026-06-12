# Spec 021 — Elegibilidade por thresholds do Acordo UE-Mercosul

**Fase:** 1 (MVP) · **Prioridade:** P0 · **Tier:** todos · **Depende de:** 000, 011 · **Status:** 📋 não iniciado

## Contexto

O diferencial imediato sobre qualquer alerta genérico: marcar cada tender como **coberto ou não pelo capítulo de compras do acordo**. Para o europeu, isso responde "tenho tratamento nacional neste pregão brasileiro?"; para o brasileiro na UE, o TED já é, por construção, acima dos thresholds europeus.

## Base de domínio (verificada no OJ L 2026/184, CELEX 22026A00184)

> **Corrigido em 12/06/2026:** os valores em SDR abaixo foram verificados LITERALMENTE no Apêndice 12-C-1 do Acordo UE-Mercosul (OJ L 2026/184 de 27/02/2026). Os valores anteriores (~SDR 330.000 / 8.000.000) estavam errados (eram aproximações de fontes jurídicas secundárias) — ver Resoluções.

- **Brasil — governo central (Apêndice 12-C-1):**
  - Anos 1–7: bens/serviços **SDR 216.000** · obras **SDR 8.000.000**
  - A partir do 8º ano: bens/serviços **SDR 130.000** · obras **SDR 5.000.000**
- **Brasil — sub-central/estados (Apêndice 12-C-2):** SDR 216.000 / 8.000.000 **sem cláusula de convergência**; cobertura por estado com exceções estaduais (lista longa) — modelar entidade-a-entidade; até modelar → flag `check` para sub-central BR.
- **Conversão cambial para comparação (Annex 12-N):** cada Estado converte o threshold para moeda nacional usando a **média de 2 anos das taxas SDR do FMI** (International Financial Statistics) com corte em 1/outubro do ano anterior; o valor convertido é **fixo por ano-calendário** (1/jan a 31/dez). Comparação = valor do tender em BRL vs. threshold em BRL fixo anual — **NÃO é conversão diária do tender**. FX diário ainda é útil para exibição na UI, mas não para o gate de threshold.
- **Carve-outs do Brasil:** compras do SUS (Note 1(d), Apêndice 12-C-7) — atenção: Min. Saúde é entidade listada mas compras SUS excluídas; alimentação escolar / agricultura familiar (Note 1(c)); TI sensível/criptografia; certos têxteis NCM p/ Defesa/Justiça/Educação.
- **Reservas do Brasil mesmo em compras cobertas:** margens de preferência nacionais + **set-asides de até 25% para ME/EPP domésticas** (Note 4, Apêndice 12-C-7, baseado em LC 123/2006).
- **Entidades centrais BR cobertas (12-C-1):** Executivo (Presidência + ministérios incluindo Min. Saúde), Judiciário (STF, STJ, STM, TST, TSE, CNJ, justiças, MPU, DPU), Legislativo (Câmara, Senado, TCU). **Excluídos nominalmente:** INCRA, AEB, CNEN, INPI.
- **Lado UE (Apêndice 12-A-1):** central SDR 130.000 / obras SDR 5.000.000. **Apêndice 12-A-2: UE NÃO cobre sub-central para o Brasil** (condicional a melhorias futuras do BR) → aviso TED de entidade regional/municipal **nunca** recebe `covered` para fornecedor BR.
- **UE 2026–27 (thresholds das diretivas, já refletidos no TED):** €140.000 central, €216.000 subcentral, €5.404.000 obras (Regs. Delegados (UE) 2025/2152, 2025/2150, 2025/2151 — vigentes desde 1/1/2026).
- **Vigência:** iTA em aplicação provisória desde 01/05/2026 (Notice 2026/868, OJ L 15/04/2026, CELEX 22026X00868). Pedido de Opinião ao TJUE (PE, 21/01/2026, moção B10-0060/2026) NÃO suspende a aplicação provisória; nº do caso TJUE ainda não público.

## Requisitos funcionais

1. **Classificador determinístico** (função pura, sem LLM) que atribui `tenders.agreement_flag`:
   - `covered` — valor ≥ threshold aplicável E entidade/objeto não excluídos pelos anexos;
   - `below_threshold` — valor conhecido < threshold;
   - `excluded` — carve-out identificável (saúde pública/alimentação) ou entidade fora da cobertura;
   - `check` — valor sigiloso/ausente, entidade de cobertura incerta, ou obras vs. bens indeterminável.
   Na dúvida, **sempre `check`** — falso "covered" é pior que pedir verificação.
2. **Distinção bens/serviços vs. obras:** heurística inicial por modalidade + palavras-chave no objeto (`obra`, `engenharia`, `construção`…); casos ambíguos → `check`. Evoluir com CATMAT/CATSER quando a spec 061 existir.
3. **Tabela de thresholds versionada** (`agreement_thresholds`): valores em SDR (unidade primária do acordo) + datas de vigência das fases de convergência. Nunca hardcodar valores no código.
4. **Conversão cambial:**
   - Tabela `fx_rates` (par, taxa, data, fonte) atualizada por job diário para **exibição** de valores convertidos na UI.
   - **Para o gate de threshold:** usar o valor BRL anual fixado conforme Annex 12-N (média SDR de 2 anos, corte 1/out; valor BRL válido 1/jan–31/dez) — NÃO a taxa diária.
   - **Fontes de FX (✅ RESOLVIDO 12/06/2026):**
     - EUR/BRL: BCE eurofxref (`https://www.ecb.europa.eu/stats/eurofxref/eurofxref-daily.xml`, ~16h CET, CC0/uso comercial livre com atribuição "Source: ECB"; EUR/BRL direto disponível).
     - BRL/USD: BACEN PTAX via Olinda OData (`https://olinda.bcb.gov.br/olinda/servico/PTAX/versao/v1/odata/`; formato de data MM-DD-YYYY; boletim Fechamento; licença ODbL uso comercial OK).
     - SDR: calcular internamente com basket fixo 2022–27 (⚠️ confirmar montantes SDR manualmente na página do FMI antes do go-live — FMI bloqueia automação com HTTP 403 e licença comercial incerta).
   - Dias sem cotação: usar última disponível + flag `stale` no registro.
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

- ✅ RESOLVIDO (12/06/2026): valores SDR e lista de entidades cobertas — verificados no OJ L 2026/184; ver seção Resoluções e correção na Base de Domínio acima.
- ✅ RESOLVIDO (12/06/2026): regra de data/taxa cambial para comparação com thresholds — Annex 12-N: média SDR de 2 anos, corte 1/out, valor fixo anual; ver Requisito 4 acima.
- ⚠️ ADIADO (12/06/2026): montantes SDR do basket FMI 2022–27 — confirmar manualmente na página do FMI antes do go-live (automação bloqueada; licença incerta).
- Risco regulatório: decisão negativa do TJUE pode encerrar a aplicação provisória → o flag vira "cobertura prevista pelo acordo (suspenso)"; manter essa string de estado prevista desde já.
- Risco do marco temporal de convergência (7 anos): "entry into force" é juridicamente ambíguo sob aplicação provisória → data da virada **configurável** (não hardcodar); flag `check` perto da virada.

## Resoluções de verificação (12/06/2026)

Verificado LITERALMENTE no OJ L 2026/184 de 27/02/2026 (CELEX 22026A00184, XML Formex do cellar EUR-Lex) em 12/06/2026.

### CORREÇÃO CRÍTICA 1 — Thresholds SDR (Brasil, governo central)

- **Era na spec:** ~SDR 330.000 (bens/serviços) / ~SDR 8.000.000 (obras).
- **Verificado no OJ (Apêndice 12-C-1):**
  - Anos 1–7: **SDR 216.000** (bens/serviços) · **SDR 8.000.000** (obras).
  - A partir do 8º ano: **SDR 130.000** (bens/serviços) · **SDR 5.000.000** (obras).
- **Texto corrigido na seção "Base de domínio"** acima.
- **Item:** ⚠️ VERIFICAR valores SDR → ✅ RESOLVIDO (12/06/2026)

### CORREÇÃO CRÍTICA 2 — Conversão cambial para threshold

- **Era na spec:** comparação com a taxa do dia da publicação do tender.
- **Verificado (Annex 12-N):** threshold convertido com média de 2 anos das taxas SDR do FMI, corte 1/out do ano anterior, **fixo por ano-calendário (1/jan–31/dez)**. A taxa diária é irrelevante para o gate; serve apenas para exibição.
- **Texto corrigido no Requisito 4** acima.
- **Item:** ⚠️ VERIFICAR regra cambial → ✅ RESOLVIDO (12/06/2026)

### Entidades centrais BR cobertas (Apêndice 12-C-1)

Executivo: Presidência + todos os ministérios (incluindo Min. Saúde — mas compras SUS carve-out separado).
Judiciário: STF, STJ, STM, TST, TSE, CNJ, TRFs, TRTs, justiças federal/trabalhista, MPU, DPU.
Legislativo: Câmara dos Deputados, Senado Federal, TCU.
**Excluídos nominalmente:** INCRA, AEB, CNEN, INPI.

### Sub-central BR (Apêndice 12-C-2)

SDR 216.000 / 8.000.000 sem convergência. Lista de estados com exceções específicas — modelar entidade-a-entidade na fase 2. Até lá: flag `check` para toda entidade sub-central BR.

### Carve-outs (Apêndice 12-C-7)

- Note 1(c): alimentação escolar / agricultura familiar.
- Note 1(d): compras do SUS — **atenção**: Min. Saúde está na lista de entidades cobertas, mas compras SUS são excluídas; heurística: na dúvida → `check`.
- Note 3: margens de preferência nacionais.
- Note 4: set-aside ME/EPP até 25% (LC 123/2006).
- Exclusões setoriais: TI sensível/criptografia; certos têxteis NCM p/ Defesa/Justiça/Educação.

### Lado UE (Apêndices 12-A-1 e 12-A-2)

- 12-A-1: central SDR 130.000 / obras SDR 5.000.000.
- 12-A-2: **UE NÃO cobre sub-central para o Brasil** (condicional a melhorias futuras do BR) → aviso TED de entidade regional/municipal: `agreement_flag` nunca = `covered` para fornecedor BR.

### Status do acordo

Aplicação provisória desde 01/05/2026 confirmada (Notice 2026/868, OJ L 15/04/2026, CELEX 22026X00868). Pedido de Opinião ao TJUE (PE, 21/01/2026, moção B10-0060/2026) NÃO suspende a aplicação provisória em curso. Número do caso TJUE ainda não público — monitorar via spec 090.

### Thresholds UE 2026–27 (Diretivas)

Confirmados: Reg. Delegado (UE) 2025/2152 (Dir. 2014/24): €5.404.000 obras, €140.000 central, €216.000 subcentral. Reg. 2025/2150 (utilities): €432.000 / €5.404.000. Reg. 2025/2151 (concessões): €5.404.000. Vigentes desde 1/1/2026.

### Fontes FX (verificadas)

| Fonte | URL | Uso | Observação |
|---|---|---|---|
| BCE eurofxref | ecb.europa.eu/stats/eurofxref/eurofxref-daily.xml | EUR/BRL diário (exibição) | ~16h CET; CC0; atribuição "Source: ECB" |
| BACEN PTAX (Olinda) | olinda.bcb.gov.br/olinda/servico/PTAX/... | BRL/USD diário (exibição) | Formato data MM-DD-YYYY; ODbL |
| FMI SDR basket | Calcular internamente | Gate de threshold | Automação bloqueada (403); confirmar montantes manualmente |

Basket SDR 2022–27 (⚠️ confirmar montantes manualmente antes do go-live): USD 0,57813 · EUR 0,37379 · CNY 1,0174 · JPY 13,452 · GBP 0,085946.

### Fontes primárias
- OJ L 2026/184 de 27/02/2026 (CELEX 22026A00184) — texto vinculante do acordo
- Notice 2026/868 (OJ L 15/04/2026, CELEX 22026X00868) — entrada em vigor provisória
- Regs. Delegados (UE) 2025/2150-2152
- **Confiança:** alta (texto lido no EUR-Lex, XML Formex)
