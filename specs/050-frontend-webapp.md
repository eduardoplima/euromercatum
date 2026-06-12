# Spec 050 — Frontend webapp (Next.js)

**Fase:** 1 (MVP) · **Prioridade:** P0 · **Tier:** todos · **Depende de:** 000, 040; consome 010/011/020/021 · **Status:** 📋 não iniciado

## Objetivo

App web sóbrio e rápido, B2B, bilíngue (PT/EN), onde o usuário busca tenders, lê resumos no próprio idioma, gerencia buscas salvas e assinatura.

## Páginas e rotas (MVP)

| Rota | Conteúdo |
|---|---|
| `/` (landing, pública) | proposta de valor, pricing €49/99/199 publicado (transparência é arma competitiva), CTA trial; versões PT e EN |
| `/regulatorio` (pública) | monitor regulatório (spec 090) — lead magnet/SEO |
| `/app` | dashboard: novos matches por busca salva, prazos próximos, estado da assinatura |
| `/app/search` | busca com filtros: texto, fonte (TED/PNCP), país/UF/NUTS, CPV (autocomplete), modalidade, faixa de valor, `agreement_flag`, deadline; URL-state (filtros compartilháveis) |
| `/app/tenders/[id]` | detalhe: resumo estruturado no idioma do usuário (com `uncertain_fields` como "não informado"), original + link à fonte, flag de elegibilidade **com disclaimer**, anexos, atribuição da fonte (CC BY 4.0 p/ TED) |
| `/app/searches` | CRUD de buscas salvas (limites por tier) |
| `/app/settings` | perfil, idioma, organização, notificações |
| `/app/billing` | plano atual, upgrade, link ao Customer Portal |

## Requisitos

1. **i18n** com dicionários PT/EN desde o início (lib a decidir no scaffolding — registrar); zero strings hardcoded; datas/números formatados por locale.
2. **Dados:** leitura server-side via camada de dados própria sobre o Postgres (respeitando o isolamento por org da spec 040) + route handlers para ações sensíveis (checkout, etc.). Busca de tenders paginada server-side; sem carregar listas gigantes no cliente.
3. **Gating na UI** consome o módulo `entitlements` (spec 040): funcionalidade bloqueada aparece com cadeado + CTA, nunca some silenciosamente.
4. **Estados de qualidade:** todo dado incerto tem tratamento explícito — valor sigiloso ("orçamento sigiloso"), resumo pendente ("resumo em processamento"), flag `check` ("verificação necessária").
5. **Performance:** lista de busca responde < 1s p95 com índices adequados; detalhe usa o resumo cacheado (nunca chama LLM on-request).
6. **Acessibilidade:** navegável por teclado, contraste AA, labels em formulários.
7. **Design:** sóbrio/denso de informação (usuário-alvo é profissional de BD/consultoria); shadcn/ui como base; sem dependência de design externo.

## Critérios de aceite

1. Jornada completa clicável: landing → trial → onboarding (criar 1ª busca salva) → ver matches → abrir detalhe com resumo PT/EN → upgrade.
2. Troca de idioma altera 100% da UI (auditoria de strings hardcoded no CI ou por grep no PR).
3. Filtros refletidos na URL; link colado em outra sessão reproduz a busca.
4. Lighthouse ≥ 90 em acessibilidade nas rotas principais.
5. Disclaimer de elegibilidade presente em todo lugar onde `agreement_flag` aparece (teste de componente).

## Riscos / verificar antes de codar

- ✅ Decisão registrada (jun/2026): hospedagem **self-hosted no VPS Hetzner** — Next.js em container Docker (build `output: 'standalone'`) atrás do reverse proxy definido em `infra/`; assets estáticos servidos pelo proxy.
- ⚠️ VERIFICAR: fonte do autocomplete de CPV (lista oficial ~9.000 códigos multilíngue) — baixar do Publications Office e versionar em `packages/shared`.
