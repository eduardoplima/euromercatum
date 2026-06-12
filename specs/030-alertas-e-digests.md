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

- ⚠️ VERIFICAR/DECIDIR (bloqueante): provedor de e-mail transacional (ex.: Resend, Postmark, SES). Critérios: deliverability, webhooks de bounce, preço no volume projetado (centenas/dia no MVP), região UE se possível. Registrar decisão aqui e no CLAUDE.md.
- Deliverability é risco de produto nº1 deste spec: aquecer domínio, começar com volume baixo, monitorar bounce/spam rate desde o dia 1.
