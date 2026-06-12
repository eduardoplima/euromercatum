# Spec 071 — Integrações Slack e Microsoft Teams

**Fase:** 2 · **Prioridade:** P2 · **Tier:** Pro+ · **Depende de:** 030, 070 · **Status:** 📋 não iniciado

## Contexto

Entrega push em Slack/Teams é aposta validada pelo benchmark (Jorpex entrega via Slack/e-mail/Teams como diferencial de conveniência). Para consultorias (futuro tier Agency), o canal por cliente é especialmente valioso.

## Requisitos funcionais

1. **Mecanismo (MVP da feature): incoming webhooks** — o usuário cola a URL do webhook do seu workspace/canal; sem OAuth de app nesta fase (simplicidade de fundador solo). Uma busca salva pode ter 0..n destinos webhook.
2. **Formato da mensagem:** compacto — título traduzido, comprador + país, valor/“sigiloso”, deadline, flag do acordo, link para o detalhe no app. Slack: Block Kit simples; Teams: card compatível com webhook. Sem despejar o resumo inteiro no canal (o app é o destino).
3. **Cadência:** mesma janela do digest (não spamear por item, exceto opção "tempo real" para watchlists, off por padrão).
4. **Robustez:** retry com backoff em falha; 3 falhas consecutivas → desativar destino e avisar por e-mail; URLs de webhook armazenadas cifradas; nunca logar a URL completa.
5. **Validação no cadastro:** mensagem de teste imediata ("Euromercatum conectado ✅").

## Critérios de aceite

1. Busca salva entrega no Slack e no Teams reais (workspaces de teste) com formatação correta.
2. Webhook inválido/revogado: 3 falhas → destino desativado + e-mail enviado (teste com mock).
3. Gating Pro+ aplicado.
4. URLs cifradas em repouso e ausentes dos logs (verificação no PR).

## Riscos / verificar antes de codar

- ⚠️ VERIFICAR: estado atual dos incoming webhooks no Teams (a Microsoft vem migrando conectores legados para Workflows/Power Automate) — confirmar na doc da Microsoft o mecanismo suportado em 2026 e ajustar o formato do payload de acordo.
- ⚠️ VERIFICAR: limites de rate dos webhooks do Slack (doc oficial) para dimensionar o batching.
- Futuro (não agora): app Slack com OAuth para instalação multi-canal no tier Agency — registrar como possível evolução na spec 100.
