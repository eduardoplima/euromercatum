# Spec 070 — Buscas salvas, watchlists e calendário de prazos

**Fase:** 2 · **Prioridade:** P1 · **Tier:** Starter+ (watchlists/calendário: Pro+) · **Depende de:** 030, 040, 050 · **Status:** 📋 não iniciado

## Objetivo

Transformar a busca em workflow recorrente: buscas salvas robustas (já esboçadas na spec 030), watchlists de compradores/empresas e calendário de prazos — as features que os concorrentes provam ser as mais usadas (saved searches, alertas, tracking de prazos).

## Requisitos funcionais

1. **Buscas salvas v2:** nome, descrição, modo `filters` (spec 030) ou `semantic` (spec 060), canais de entrega (e-mail; Slack/Teams via spec 071), cadência. Limites por tier via `entitlements`. Duplicar busca em 1 clique.
2. **Watchlist de compradores:** seguir `buyer` (por `buyer_tax_id`/nome normalizado); notifica novo tender ou award do comprador seguido. Página do comprador: tenders recentes, awards (quando spec 080 existir), totais por ano.
3. **Watchlist de empresas (concorrentes/parceiros):** seguir vencedores por `winner_tax_id`/nome; notifica novo award. Depende dos dados da spec 080 — entregar a UI preparada e ativar quando os awards chegarem.
4. **Calendário de prazos:** visão de calendário/lista dos `deadline_at` dos tenders marcados como "acompanhando" (ação explícita do usuário no detalhe do tender); lembretes por e-mail T-7 e T-2 dias; **export ICS** (feed por token secreto) para Google/Outlook.
5. **Estados do tender acompanhado:** `tracking` → `submitted?` (auto-anotação do usuário) → `closed/awarded` (do pipeline). Sem gestão de proposta — anotação simples, não CRM (fora de escopo permanente).

## Critérios de aceite

1. Usuária Pro segue um comprador e recebe notificação quando novo tender dele entra na ingestão (teste de integração com fixture).
2. Calendário mostra prazos corretos no fuso do usuário; feed ICS importa no Google Calendar e atualiza quando um tender é adicionado.
3. Lembretes T-7/T-2 disparam uma única vez (idempotência testada).
4. Limites por tier aplicados (Starter sem watchlist; contagem de buscas salvas).
5. Nada nesta spec cria fluxo de "gestão de proposta" (revisão de escopo no PR).

## Riscos / verificar antes de codar

- Normalização de nomes de comprador no TED (sem CNPJ): definir chave de entidade (identificador do eForms quando existir + nome normalizado como fallback) — alinhar com a resolução de entidades da spec 080 para não criar duas normalizações divergentes.
- Token do feed ICS é um vazamento em potencial (URL contém acesso): tokens revogáveis e escopo mínimo (só datas/títulos).
