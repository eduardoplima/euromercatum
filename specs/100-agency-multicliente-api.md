# Spec 100 — Tier Agency: multi-cliente e API pública

**Fase:** 3 (lead product comercial) · **Prioridade:** P1 · **Tier:** Agency · **Depende de:** 040, 060, 070, 080 · **Status:** 📋 não iniciado

## Contexto

O cliente B2B2B (consultoria de entrada, câmara de comércio — AHK São Paulo, Eurocâmaras —, escritório, despachante) gere uma **carteira de clientes**. O tier Agency (€199) precifica por **perfil de cliente, não por assento** — evitando o atrito per-seat do Stotles — e adiciona API. É o lead product da estratégia.

## Requisitos funcionais

1. **Perfis de cliente:** entidade `client_profiles` dentro da org Agency: nome do cliente final, descrição/perfil semântico próprio (spec 060), buscas salvas próprias, destinos de entrega próprios (e-mails do cliente final, canal Slack/Teams dedicado — spec 071). Tudo que era "da org" passa a poder ser "do perfil".
2. **Precificação por perfil:** plano base inclui N perfis (definir N=5 como hipótese inicial; validar comercialmente); perfis adicionais como item de assinatura no Stripe (quantity-based). `entitlements` passa a responder `limit(org,'client_profiles')`.
3. **Visão de carteira:** dashboard Agency com matriz perfil × (novos matches, prazos próximos, awards relevantes); troca de contexto de perfil em 1 clique; relatório semanal consolidado por e-mail para o dono da org.
4. **Branding leve nos digests do perfil:** "preparado por {consultoria} via Euromercatum" (white-label completo fica explicitamente para depois — registrar como fora desta spec).
5. **API pública (read-only) v1:**
   - Auth por API key por org (criar/revogar na UI; hash em repouso; prefixo identificável `emk_`).
   - Endpoints: `GET /v1/tenders` (filtros equivalentes à busca, incl. expansão CPV↔CATMAT aplicada — **sem** endpoint de dump do mapeamento, que é o moat), `GET /v1/tenders/{id}` (com resumos), `GET /v1/awards`, `GET /v1/saved-searches/{id}/matches`.
   - Rate limit por key (definir valor inicial, ex.: 60 req/min — registrar); paginação por cursor; versionamento por prefixo de rota; OpenAPI publicado.
   - Termos: proibido redistribuir em massa; atribuição das fontes preservada nos payloads (campo `attribution`).
6. **Auditoria:** log de uso de API por key (endpoint, contagem/dia) visível na UI.

## Critérios de aceite

1. Org Agency cria 3 perfis, cada um com busca e destino próprios; digests saem segregados por perfil (cliente A não vê matéria do cliente B).
2. Adicionar 6º perfil dispara cobrança incremental correta no Stripe (modo teste).
3. API: chave criada na UI consulta `GET /v1/tenders?country=BR&flag=covered` com paginação; chave revogada recebe 401; estouro de rate limit recebe 429 com `Retry-After`.
4. OpenAPI validado e publicado em `/api/docs`.
5. Nenhuma rota expõe o mapeamento CPV↔CATMAT em bulk (teste explícito).

## Riscos / verificar antes de codar

- Decisão comercial pendente (não técnica): N de perfis incluídos e preço do adicional — validar com 2–3 prospects Agency antes de fixar; registrar aqui.
- API pública cria superfície de abuso/custo: começar com allowlist de orgs (beta) antes de self-service geral.
