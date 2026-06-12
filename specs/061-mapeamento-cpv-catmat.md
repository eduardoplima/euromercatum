# Spec 061 — Mapeamento CPV ↔ CATMAT/CATSER (camada de equivalência semântica)

**Fase:** 2 · **Prioridade:** P1 (é o **moat** do produto) · **Tier:** Pro+ · **Depende de:** 060 · **Status:** 📋 não iniciado

## Contexto

**Não existe mapeamento oficial público CPV↔CATMAT** (lacuna verificada). O CPV (~9.000 códigos, multilíngue, UE) e o CATMAT/CATSER (catálogos federais brasileiros no Compras.gov.br, base Federal Supply Classification) são os vocabulários que estruturam cada lado. Quem tiver uma tabela de equivalência confiável habilita: busca cross-market por categoria, benchmark de preços (spec 080) e filtros bidirecionais — e é defensável porque exige curadoria de domínio, não só tecnologia.

## Abordagem

Bootstrap por embeddings + curadoria humana contínua (human-in-the-loop). A tabela curada é o ativo; o pipeline é só o gerador de candidatos.

## Requisitos funcionais

1. **Ingestão dos vocabulários:** CPV oficial (todas as divisões/grupos/classes/categorias, com labels PT e EN) e CATMAT/CATSER (códigos + descrições). Versionar os dumps em storage; tabela `vocab_terms` (scheme, code, label, lang, parent_code, version).
2. **Geração de candidatos:** embedar labels (mesmo serviço da spec 060); para cada código CATMAT/CATSER, top-5 CPVs por similaridade (e vice-versa); gravar em `vocab_mapping_candidates` (from, to, score, model).
3. **Curadoria:** UI interna mínima (rota admin) para aprovar/rejeitar/ajustar candidato e marcar tipo de relação: `exact` | `broader` | `narrower` | `related`. Aprovados vão para `vocab_mappings` (versionada, com autor e data). Meta inicial: **curar os top-N códigos por volume de gasto** (Pareto), não os 9.000.
4. **Uso no produto:** filtro por CPV numa busca "explode" para os CATMATs equivalentes no lado BR (e vice-versa), com indicação de confiança; o join do benchmark (spec 080) usa **apenas mapeamentos curados** (nunca candidatos crus).
5. **Avaliação contínua:** golden set de ≥200 pares validados manualmente; métrica de precision dos candidatos (quanto da top-5 é aprovada) reportada por versão de modelo — também serve de critério no A/B da spec 060.
6. **Propriedade intelectual:** a tabela curada não é exposta em bulk pela API pública (spec 100 expõe só a expansão aplicada a consultas, não o dump).

## Critérios de aceite

1. Vocabulários completos ingeridos e versionados; contagens batem com as fontes oficiais (registrar números).
2. Pipeline de candidatos roda ponta a ponta; precision@5 dos candidatos ≥ 60% no golden set inicial (se menor, iterar modelo/pré-processamento antes de escalar curadoria).
3. ≥300 mapeamentos curados cobrindo as categorias-alvo dos primeiros clientes (TI, construção, dispositivos médicos — verticais citadas nas entrevistas da fase 0).
4. Busca com CPV `30200000` (equipamento informático) retorna tenders PNCP relevantes via mapeamento, demonstrável na UI.
5. `procurement-domain-reviewer` valida amostra de 30 mapeamentos curados (taxa de concordância ≥ 90%).

## Riscos / verificar antes de codar

- ⚠️ VERIFICAR: fonte e formato de download oficiais e atuais do CATMAT/CATSER (Compras.gov.br / dados abertos) e do CPV multilíngue (Publications Office) — e periodicidade de atualização de cada um.
- ⚠️ VERIFICAR: existência de qualquer mapeamento semioficial (CATMAT↔NCM, NCM↔CPC, CPC↔CPV poderiam dar um caminho indireto) antes de assumir bootstrap puro por embedding — uma ponte por NCM/CPC, se existir, melhora muito os candidatos.
- Granularidades diferentes (CATMAT é mais granular que CPV em vários domínios): o modelo de relação `broader/narrower` existe exatamente para isso — não forçar `exact`.
