# Spec 081 — Renewal radar (inteligência de expiração de contratos)

**Fase:** 3 · **Prioridade:** P2 · **Tier:** Agency · **Depende de:** 080 · **Status:** 📋 não iniciado

## Contexto

O hallmark do Stotles (contract expiry intelligence, pré-engajamento 12–24 meses antes do edital) transformado para o corredor do acordo: alertar intermediários sobre contratos — sobretudo brasileiros — que, na **renovação provável**, estarão acima do threshold e portanto abertos a fornecedores europeus. Alto valor, justifica o tier Agency.

## Requisitos funcionais

1. **Cálculo da janela de expiração:** a partir de `awards.contract_end_at` quando disponível (eForms tem duração do contrato; PNCP: vigência nos dados de contrato — ⚠️ VERIFICAR campo exato no endpoint de contratos, junto com a spec 080). Quando só há duração + data de assinatura, derivar; quando nada há, **não estimar** no MVP da feature (sem chute).
2. **Score de renovação:** heurística transparente por sinais: contrato recorrente do mesmo comprador na mesma categoria nos últimos N anos (forte), categoria de serviço contínuo (médio), valor acima do threshold do acordo na data projetada (gate). Exibir **nível de confiança (alto/médio/baixo) + os sinais**, nunca um número falso-preciso.
3. **Radar:** visão filtrável (categoria mapeada, país/UF, janela 6/12/18/24 meses, valor projetado vs threshold) + assinatura de alertas ("contratos de TI no BR federal expirando em 12–18 meses acima do threshold").
4. **Honestidade de dados:** cada item mostra a proveniência (data fim explícita vs derivada) e o disclaimer de que renovação/novo certame não é garantido.
5. **Integração:** itens do radar podem ir para a watchlist/calendário (spec 070) e para canais Slack/Teams (spec 071).

## Critérios de aceite

1. Backtest: usando dados de 2024–25, ≥X% dos contratos marcados "alta confiança" tiveram novo certame do mesmo comprador/categoria em ±6 meses da janela prevista (definir X após o primeiro backtest e registrar aqui — é a calibração, não um chute a priori).
2. Nenhum item no radar sem fonte de data (explícita ou derivada documentada).
3. Filtro por threshold usa a tabela versionada da spec 021 (incl. convergência do ano 7).
4. Gating Agency aplicado.

## Riscos / verificar antes de codar

- ⚠️ VERIFICAR: disponibilidade e qualidade reais de `contract_end`/vigência nas duas fontes — esta spec só avança se a cobertura mínima existir (medir na spec 080 e registrar o número aqui antes de começar).
- Risco de produto: radar com baixa precisão queima credibilidade — lançar como beta fechado com 2–3 clientes Agency e calibrar antes de geral.
