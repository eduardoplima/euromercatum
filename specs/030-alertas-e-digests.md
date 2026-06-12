# Spec 030 — Alertas e digests por e-mail

**Fase:** 1 (MVP) · **Prioridade:** P0 · **Tier:** todos (cadência varia) · **Depende de:** 000, 010, 011, 020, 040 · **Status:** 📋 não iniciado

## Objetivo

Entregar diariamente (Starter+) ou semanalmente (Free) um digest por e-mail com os tenders que casam com as buscas salvas do usuário, com resumo no idioma dele e link para o detalhe.

## Requisitos funcionais

1. **Matching MVP (pré-spec 060):** busca salva = filtros estruturados (palavras-chave com OR/AND simples, países/UFs/NUTS, faixa de valor, `agreement_flag`, fonte, CPV/modalidade). Match por SQL (full-text + filtros); o matching semântico chega na spec 060 sem quebrar este contrato.
2. **Job diário** `send_digests` (Dagster ou cron no app — decidir e registrar): para cada usuário com digest devido, montar e-mail com os matches desde o último envio, agrupados por busca salva, máx. 20 itens (resto vira "ver todos no app").
3. **Conteúdo do item:** título traduzido, comprador, país/UF, valor (ou "sigiloso"), deadline com contagem regressiva, `agreement_flag`, link.
4. **Limites por tier (enforced no envio, fonte: spec 040):** Free = digest semanal, 1 busca salva, 5 resumos/mês (itens além do limite aparecem sem resumo, com CTA de upgrade); Starter+ = diário, resumos ilimitados.
5. **Templates** PT e EN (ES depois), texto + HTML simples, responsivos; idioma vem do perfil do usuário.
6. **Higiene de e-mail:** unsubscribe de um clique (header `List-Unsubscribe` + link), preferências por busca salva, supressão automática de bounces/complaints via webhooks do provedor, domínio próprio com SPF/DKIM/DMARC.
7. **Idempotência:** tabela `digest_sends` (user, busca, janela, enviado_em); reprocessar o job não reenvia a mesma janela.
8. **Free lead magnet:** o digest semanal Free inclui o bloco do monitor regulatório (spec 090).

## Critérios de aceite

1. Usuário de teste com 2 buscas salvas recebe digest com itens corretos, sem duplicatas entre dias consecutivos.
2. Unsubscribe funciona e é respeitado no ciclo seguinte; bounce simulado suprime o endereço.
3. Limites do Free aplicados (semanal, 5 resumos) e verificados por teste.
4. Reexecução do job no mesmo dia: zero reenvios.
5. Renderização verificada em Gmail e Outlook (screenshot no PR).

## Riscos / verificar antes de codar

- ✅ RESOLVIDO (12/06/2026): provedor de e-mail transacional — **Resend** (plano Pro+, sending region UE). Ver seção Resoluções.
- Deliverability é risco de produto nº1 deste spec: aquecer domínio, começar com volume baixo, monitorar bounce/spam rate desde o dia 1.

## Resoluções de verificação (12/06/2026)

### Provedor de e-mail: Resend

- **Decisão:** ✅ **Resend** (12/06/2026).
- **Sending region UE:** Ireland (eu-west-1) disponível no plano Pro+.
- **SDKs oficiais:** TypeScript (`resend`) e Python (`resend`).
- **Webhooks:** bounce / complaint / delivery → endpoint `/api/webhooks/email` + tabela de supressão.
- **Preço:** $20/mês para 50.000 e-mails (Pro).
- **Rate limit da API:** 5 req/s → throttling obrigatório no job `send_digests`.
- **List-Unsubscribe:** nativo.
- **Ressalva GDPR:** metadados de conta ficam nos EUA (SCCs + DPA cobrem GDPR para B2B); full EU residency disponível apenas com SES/Brevo — adiável para contrato Enterprise que exigir.
- **Item:** ⚠️ VERIFICAR/DECIDIR provedor → ✅ RESOLVIDO (12/06/2026)

**Descartados:**
- Postmark — sem infraestrutura UE, mais caro.
- SES — ~10× mais barato em escala, mas operação manual demais para fundador solo; revisar acima de ~100k e-mails/mês na Fase 2.

### Fontes
- resend.com/pricing · resend.com/docs/dashboard/domains/regions · resend.com/security/gdpr
- **Confiança:** alta
