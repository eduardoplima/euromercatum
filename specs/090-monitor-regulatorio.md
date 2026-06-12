# Spec 090 — Monitor regulatório do Acordo UE-Mercosul

**Fase:** 1 (lançar cedo — lead magnet) · **Prioridade:** P1 · **Tier:** Free+ · **Depende de:** 000 (mínimo) · **Status:** 📋 não iniciado

## Contexto

O acordo vive instabilidade jurídica: iTA em aplicação provisória desde 01/05/2026; em 21/01/2026 o Parlamento Europeu remeteu ao TJUE a questão do *splitting* (334×324, 11 abstenções), suspendendo o consentimento — estimativas de 16–24 meses de atraso. Isso é **feature, não só ameaça**: um monitor curado do status capta e-mails de todo o ecossistema (escritórios, consultorias, câmaras), é o produto do tier Free, gera SEO e é o hedge caso o capítulo de compras recue. Baixa complexidade, alto valor de confiança.

## Requisitos funcionais

1. **Modelo:** `regulatory_events` (data, categoria, título, resumo curto, fonte primária com URL, impacto: informativo/relevante/crítico) + `regulatory_status` (snapshot atual: estado do iTA, do caso no TJUE, ratificações do EMPA por Estado-membro, salvaguardas).
2. **Categorias monitoradas:** caso TJUE; aplicação provisória do iTA; ratificações nacionais do EMPA; regulamentos/Notices de implementação no OJ (ex.: salvaguarda bilateral agrícola adotada em 05/03/2026); mudanças de thresholds/cobertura.
3. **Coleta semiautomática:** jobs leves que vasculham fontes primárias (EUR-Lex/OJ, Curia, Consilium, DG Trade — ⚠️ VERIFICAR disponibilidade de RSS/feeds oficiais de cada uma) e criam **rascunhos numa fila de curadoria**; nada publica sem aprovação humana (admin UI mínima). Curadoria humana é o produto aqui — o fundador valida cada entrada.
4. **Página pública `/regulatorio`** (PT/EN): timeline + snapshot de status + assinatura de e-mail (entra no funil Free). Conteúdo em MDX/banco com SEO básico (títulos, descrições, sitemap).
5. **Distribuição:** bloco no digest semanal Free (spec 030); eventos `crítico` podem disparar e-mail dedicado a todos os assinantes.
6. **Disciplina editorial:** toda entrada cita a fonte primária; resumo neutro e factual; sem previsão jurídica ("o tribunal vai decidir X") — no máximo, relato de estimativas de terceiros com atribuição.
7. **Estados do produto ligados ao status:** se a aplicação provisória for suspensa, o snapshot muda e o flag da spec 021 passa a "cobertura prevista (suspensa)" — o monitor é a fonte dessa máquina de estados.

## Critérios de aceite

1. Página pública no ar com a timeline dos eventos reais de dez/2024 → hoje (assinatura 17/01/2026, remessa TJUE 21/01/2026, ratificações AR/UY 26/02/2026, salvaguardas 05/03/2026, vigência provisória 01/05/2026), cada um com fonte primária linkada.
2. Fila de curadoria funciona: rascunho automático → edição → publicação → aparece na página e no próximo digest.
3. Captura de e-mail funcional integrada ao funil Free.
4. `procurement-domain-reviewer` aprova o texto do snapshot de status.
5. Lighthouse SEO ≥ 90 na página pública.

## Riscos / verificar antes de codar

- ⚠️ VERIFICAR: feeds/RSS oficiais (Curia, EUR-Lex, Consilium) e termos de uso de scraping de cada fonte.
- Manter o esforço baixo é requisito: se a coleta automática ficar frágil, o fallback aceitável é 100% curadoria manual semanal (15 min) — o valor está na confiabilidade, não na automação.
