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

1. **Auth self-hosted:** magic link por e-mail + Google OAuth, com sessões persistidas no Postgres. ⚠️ DECIDIR a biblioteca (candidatas: Auth.js/NextAuth ou Better Auth — critérios: magic link e OAuth prontos, adapter Postgres, manutenção ativa; registrar a escolha e a versão aqui). Modelo: `organizations` (1+ usuários) → `org_members` (papéis: owner, member) → recursos (buscas, watchlists, perfis) pertencem à organização.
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

- ⚠️ VERIFICAR: requisitos de faturamento/IVA para vender SaaS da estrutura do fundador (PT/UE) a clientes UE e BR — configurar Stripe Tax adequadamente; isto é questão fiscal a confirmar com contador, não decidir no código.
- Decisão em aberto: preço em BRL para clientes brasileiros (conversão ~R$290/590/1.190 nos relatórios) — lançar só EUR no MVP e registrar a decisão.
