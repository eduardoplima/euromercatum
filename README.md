# Euromercatum

Inteligência em contratação pública transfronteiriça **Brasil ↔ União Europeia** (PNCP ↔ TED), construída sobre o capítulo de compras governamentais do Acordo UE-Mercosul.

> Cross-border public procurement intelligence bridging Brazil's PNCP and the EU's TED, with AI translation, summarization and agreement-threshold eligibility flags.

## O problema

Desde 1º de maio de 2026, o Acordo Interino de Comércio UE-Mercosul (iTA) abre reciprocamente os mercados de compras públicas: empresas europeias podem licitar no Brasil (federal e, em casos, subcentral) e empresas do Mercosul ganham tratamento nacional na UE acima dos thresholds. Mas:

- Nenhuma ferramenta existente faz a ponte **bidirecional** PNCP↔TED. Os incumbentes brasileiros (Effecti, ConLicitação) cobrem só o Brasil; os europeus (Jorpex, Stotles, Mercell) cobrem só UE/UK.
- A barreira linguística (PT/ES ↔ EN e demais línguas da UE) e a ausência de qualquer mapeamento oficial **CPV ↔ CATMAT/CATSER** tornam a descoberta cross-border impraticável na prática.
- A participação transfronteiriça direta na UE é estruturalmente marginal (~5% das adjudicações, segundo o Tribunal de Contas Europeu) — o cliente real é o **intermediário** (consultorias, câmaras de comércio, despachantes) que assessora a entrada, não a PME que dá o lance.

## A solução

Um micro-SaaS que:

1. **Ingere** diariamente avisos do TED (API v3, eForms) e contratações do PNCP (API pública de consulta, 13 modalidades).
2. **Traduz e resume** cada oportunidade via LLM (DeepSeek, via OpenRouter) no idioma do cliente, com cache agressivo (um resumo por tender/idioma, compartilhado entre clientes).
3. **Marca elegibilidade** sob o acordo: acima/abaixo dos thresholds, margens de preferência, set-asides ME/EPP.
4. **Conecta os vocabulários** com uma camada de equivalência semântica CPV↔CATMAT — o moat do produto.
5. **Entrega** por e-mail, Slack e Teams, com buscas salvas, watchlists e calendário de prazos.
6. **Diferenciais premium:** award intelligence comparada entre mercados, benchmark de preços cross-market, renewal radar e monitor regulatório do acordo (incl. o caso no TJUE).

**Fora de escopo permanente:** robô de lances, gestão completa de propostas, assessoria jurídica humana.

## Status

🚧 **Pré-MVP.** Este repositório contém, por enquanto, a especificação completa do produto (`specs/`), a configuração de agentes para desenvolvimento com Claude Code (`.claude/agents/`) e o `CLAUDE.md` que governa a implementação. O scaffolding de código é o primeiro item da spec 000.

## Arquitetura

```
            ┌─────────────┐         ┌─────────────┐
            │  TED API v3 │         │  PNCP API   │
            │  (eForms)   │         │ (13 modal.) │
            └──────┬──────┘         └──────┬──────┘
                   │   Dagster (Hetzner)   │
                   ▼                       ▼
            ┌──────────────────────────────────────┐
            │  Normalização → modelo unificado      │
            │  Dedup · thresholds · CPV↔CATMAT      │
            └──────────────────┬───────────────────┘
                               ▼
            ┌──────────────────────────────────────┐
            │ Postgres self-hosted + pgvector (UE) │
            │ tenders · awards · summaries · users │
            └───────┬──────────────────┬───────────┘
                    ▼                  ▼
        ┌───────────────────┐  ┌────────────────────┐
        │ LLM (OpenRouter)  │  │ Next.js webapp     │
        │ resumo+tradução   │  │ busca · alertas ·  │
        │ (lotes + cache)   │  │ billing (Stripe)   │
        └───────────────────┘  └────────────────────┘
```

## Estrutura do repositório

```
CLAUDE.md          → governa a implementação com Claude Code (leia primeiro)
specs/             → uma spec .md por funcionalidade, numeradas por fase
.claude/agents/    → subagentes especializados do Claude Code
apps/web/          → Next.js (a criar — spec 000)
pipelines/         → Dagster (a criar — spec 000)
db/                → migrações e RLS (a criar — spec 000)
content/           → guias de elegibilidade e monitor regulatório (MDX)
docs/research/     → relatórios de pesquisa que fundamentam o produto
```

## Como começar (desenvolvimento com Claude Code)

```bash
# 1. Clonar e abrir no Claude Code
claude

# 2. O CLAUDE.md é carregado automaticamente. Comece pela fundação:
> Implemente a spec 000 (arquitetura e scaffolding)

# 3. Siga a ordem de fases do índice em CLAUDE.md (010 → 011 → 020 → ...)
```

Pré-requisitos (após o scaffolding): Node 20+, pnpm, Python 3.12, uv, Docker, contas Stripe/OpenRouter/Hetzner.

## Roadmap (resumo)

| Fase | Janela | Entregas-chave |
|---|---|---|
| 0 — Validação | semanas 1–6 | 25–40 entrevistas, landing pages PT/EN, smoke test €49/99/199 |
| 1 — MVP | meses 2–4 | Ingestão TED+PNCP, resumos LLM, thresholds, digests, billing |
| 2 — Tração | meses 5–9 | Matching semântico, CPV↔CATMAT, watchlists, Slack/Teams |
| 3 — Expansão | meses 10–18 | DNCP Paraguai, Argentina/Uruguai, award analytics, tier Agency/API |

Preços-alvo: Free (lead magnet) · Starter €49 · Pro €99 · Agency €199/mês (por perfil de cliente, não por assento).

## Dados, licenças e disclaimers

- **TED:** avisos reutilizáveis para fins comerciais; conteúdo sob **CC BY 4.0** — este produto exibe atribuição ao Publications Office da UE.
- **PNCP:** dados públicos por força da Lei nº 14.133/2021 — atribuição à fonte oficial; nenhum endosso governamental implícito.
- **Não é aconselhamento jurídico.** As marcações de elegibilidade, thresholds e guias documentais são informativas; decisões de participação em licitações exigem verificação no texto oficial do acordo (Jornal Oficial da UE) e assessoria própria.
- O status regulatório do acordo pode mudar (referência ao TJUE de 21/01/2026 pendente) — ver o monitor regulatório do produto.

## Licença

Proprietário © 2026. Todos os direitos reservados. (Definir licença formal antes de qualquer distribuição.)
