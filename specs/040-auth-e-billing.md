# Spec 040 — Auth, organizações e billing (Stripe)

**Fase:** 1 (MVP) · **Prioridade:** P0 · **Tier:** todos · **Depende de:** 000 · **Status:** 📋 não iniciado

## Objetivo

Autenticação, contas organizacionais e cobrança recorrente com gating de funcionalidades por tier — o esqueleto comercial do produto.

## Tiers e direitos (fonte: definição da oferta)

| | Free | Starter €49 | Pro €99 | Agency €199 |
|---|---|---|---|---|
| Direções | monitor regulatório | 1 (TED **ou** PNCP) | bidirecional | bidirecional |
| Buscas salvas | 1 | 3 | ilimitadas* | ilimitadas* |
| Digest | semanal | diário | diário | diário |
| Resumos IA | 5/mês | ilimitados | ilimitados | ilimitados |
| Download de docs | — | ✓ | ✓ | ✓ |
| Matching semântico / watchlists / calendário | — | — | ✓ | ✓ |
| Slack/Teams | — | — | ✓ | ✓ |
| Multi-perfil de cliente + API + win-rate | — | — | — | ✓ |

\* limite técnico alto (ex.: 50) para abuso. **Agency cobra por perfil de cliente, não por assento** (ver spec 100).
Anual = 2 meses grátis (~−17%). **Trial de 14 dias sem cartão** nos tiers pagos. Moeda: EUR (avaliar BRL via Stripe depois — registrar decisão).

## Requisitos funcionais

1. **Auth self-hosted:** magic link por e-mail + Google OAuth, com sessões persistidas no Postgres. ✅ RESOLVIDO (12/06/2026): biblioteca **Better Auth v1.6.18** — ver seção Resoluções. Modelo: `organizations` (1+ usuários) → `org_members` (papéis: owner, member) → recursos (buscas, watchlists, perfis) pertencem à organização.
2. **Isolamento por organização (inegociável):** membro só lê/escreve dados da própria org. Implementação preferida: RLS no Postgres com contexto de sessão por request (ex.: `SET LOCAL app.org_id = ...` definido pela camada de dados após autenticar); alternativa mínima aceitável: escopo obrigatório por org em toda query da camada de dados. Decidir, registrar aqui e cobrir com o teste de isolamento. Tabelas de dados públicos (`tenders`, `tender_summaries`…) são leitura autenticada com limites aplicados na camada de aplicação.
3. **Stripe:** produtos/preços para os 3 tiers pagos × (mensal, anual); Checkout para assinar; Customer Portal para trocar plano/cartão/cancelar; webhooks (`checkout.session.completed`, `customer.subscription.updated/deleted`, `invoice.payment_failed`) atualizam `subscriptions` (org_id, tier, status, period_end). Webhook idempotente e verificado por assinatura.
4. **Gating central:** módulo único `entitlements` (TS) que responde `can(org, feature)` e `limit(org, resource)` lendo a tabela acima — **nenhuma checagem de tier espalhada hardcoded**. Espelho mínimo em Python para os jobs (digests).
5. **Trial:** tier pago por 14 dias sem cartão; ao expirar sem assinatura → downgrade automático para Free com e-mail avisando 3 dias antes.
6. **Dunning:** `invoice.payment_failed` → e-mail + 7 dias de carência → downgrade. Estados refletidos na UI.
7. **LGPD/GDPR:** exportação e exclusão de conta self-service (apaga dados pessoais; dados de tenders são públicos e permanecem); dados hospedados em Postgres próprio no VPS Hetzner (região UE), backups também em região UE (runbook do `devops-engineer`); política de privacidade reflete o hosting próprio.

## Critérios de aceite

1. Fluxo completo: cadastro → trial Pro → checkout → webhook ativa assinatura → portal cancela → downgrade ao fim do período. Demonstrado em modo teste do Stripe.
2. Isolamento provado por teste: usuário da org A não lê buscas da org B (teste automatizado com duas sessões autenticadas de orgs distintas).
3. `entitlements` coberto por testes para todas as células da tabela de direitos.
4. Webhook reentregue pelo Stripe não duplica efeitos (idempotência testada).
5. Exclusão de conta remove dados pessoais verificáveis e revoga sessões.

## Riscos / verificar antes de codar

- Auth self-hosted transfere a responsabilidade de segurança (fluxo de magic link, expiração de tokens, sessões, CSRF) integralmente ao projeto: usar os defaults da biblioteca escolhida, **nunca** implementar primitivas criptográficas próprias; revisar o fluxo contra uma checklist básica (ex.: OWASP ASVS, seções de autenticação/sessão) antes do lançamento.

- ✅ RESOLVIDO (12/06/2026): biblioteca de auth — Better Auth v1.6.18; ver seção Resoluções.
- ⚠️ ADIADO (12/06/2026): requisitos de faturamento/IVA — questão fiscal a resolver com contador; não bloqueia Stripe Checkout em test mode; registrar antes do go-live de cobrança real.
- Decisão em aberto: preço em BRL para clientes brasileiros (conversão ~R$290/590/1.190 nos relatórios) — lançar só EUR no MVP e registrar a decisão.

## Resoluções de verificação (12/06/2026)

### Biblioteca de auth: Better Auth v1.6.18

- **Decisão:** ✅ **Better Auth v1.6.18** (12/06/2026).
- **Razões:**
  - Magic link (`magicLink` plugin) e Google OAuth nativos.
  - Sessões em Postgres via `pg` Pool direto (Kysely interno, sem ORM adicional).
  - Plugin `organization` built-in — tabelas `organization` / `member` / `invitation` + `session.activeOrganizationId` → fonte natural do `SET LOCAL app.org_id` para RLS.
  - Auth.js/NextAuth entrou em modo manutenção e foi transferido à equipe Better Auth (github.com/nextauthjs/next-auth/discussions/13252).
- **Pacotes:** `better-auth`, `pg`, `@types/pg`.
- **Secret:** usar `secret: process.env.AUTH_SECRET` — **NÃO** criar `BETTER_AUTH_SECRET` separado.
- **Tabelas core** (gerar via `npx auth migrate`, versionar o SQL em `db/`): `user`, `session`, `account`, `verification` + `organization`, `member`, `invitation`.
- **Handler:** `/api/auth/[...all]/route.ts` com `toNextJsHandler`.
- **Gotchas conhecidos:**
  - `nextCookies()` deve ser o **último** plugin na lista.
  - Issues #1054 / #2434 sobre middleware vs. Server Actions → testar fluxo de sign-in cedo no desenvolvimento.
- **Item:** ⚠️ DECIDIR biblioteca de auth → ✅ RESOLVIDO (12/06/2026)

### IVA / faturamento

- **Item:** ⚠️ VERIFICAR requisitos IVA → ⚠️ ADIADO (12/06/2026): questão fiscal a confirmar com contador antes do go-live de cobrança real; não bloqueia implementação em test mode.

### Fontes
- better-auth.com/docs (verificação direta em 12/06/2026)
- github.com/nextauthjs/next-auth/discussions/13252
- **Confiança:** alta
