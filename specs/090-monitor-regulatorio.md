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

- ✅ RESOLVIDO (12/06/2026): feeds/RSS oficiais e termos de uso — ver seção Resoluções.
- Manter o esforço baixo é requisito: se a coleta automática ficar frágil, o fallback aceitável é 100% curadoria manual semanal (15 min) — o valor está na confiabilidade, não na automação.

## Resoluções de verificação (12/06/2026)

Feeds testados ao vivo em 12/06/2026 onde indicado.

### EUR-Lex RSS (funcionando, sem login)

Feeds predefinidos, acessíveis anonimamente:
- OJ L: `https://eur-lex.europa.eu/EN/display-feed.rss?rssId=222`
- OJ C: `rssId=221`
- Legislação PE+Conselho: `rssId=162`
- Jurisprudência TJUE: `rssId=163`

Filtro por tema: só pós-fetch (keyword "Mercosur"/"Mercosul" no título) **ou** feed personalizado com conta EU Login gratuita (busca salva → RSS).

`robots.txt` EUR-Lex: `Crawl-delay: 10s`; RSS e webservice explicitamente permitidos.
**Cadência:** 1×/dia.

### CURIA RSS (funcionando)

`https://curia.europa.eu/site/rss.jsp?lang=en&secondLang=fr` — feed geral, sem filtro por caso. Aplicar keyword filter no cliente.

Número do caso da Opinion sobre o acordo ainda não público → verificação semanal no InfoCuria até aparecer.
**Cadência:** 2×/semana.

### Consilium (bloqueado — HTTP 403)

`/press`, `/rss`, newsroom bloqueiam automação com HTTP 403. **Não usar diretamente.**

Proxy: atos formais do Conselho chegam via EUR-Lex `rssId=162`; press releases políticos → curadoria manual semanal.
**Confiança:** média.

### DG Trade RSS (funcionando)

`https://policy.trade.ec.europa.eu/node/2/rss_en`

O parâmetro `topic[0]=mercosur` **NÃO filtra corretamente** o RSS → usar feed geral + keyword filter.
**Cadência:** 2×/semana.

### Lado BR

| Fonte | Status | URL | Cadência |
|---|---|---|---|
| MDIC | Sem RSS (frágil) | fetch+diff manual | 1×/semana |
| Itamaraty Concórdia | OAuth não documentado (acordo = ID 6283) | — | Adiado |
| Agência Brasil EBC | RSS funcionando ✅ | agenciabrasil.ebc.com.br/rss/internacional/feed.xml e /economia/ | 3×/semana |
| Senado Federal | RSS funcionando ✅ | www12.senado.leg.br/noticias/rss | 2×/semana |

Agência Brasil e Senado: keyword filter "Mercosul".

### Bônus: Parlamento Europeu — Comissão INTA

`https://www.europarl.europa.eu/rss/committee/inta/en.xml` (funcionando, testado).
**Cadência:** 2×/semana.

### Eventos seed para a timeline (critério de aceite 1)

- 21/01/2026 — Referência TJUE pelo Parlamento Europeu (moção B10-0060/2026).
- 01/05/2026 — Entrada em vigor provisória do iTA (Notice 2026/868, OJ L 15/04/2026).

### Fontes
- Feeds testados ao vivo em 12/06/2026
- EUR-Lex robots.txt verificado
- **Confiança:** alta (feeds funcionando) / média (Consilium)
