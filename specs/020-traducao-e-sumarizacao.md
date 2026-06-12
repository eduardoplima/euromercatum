# Spec 020 — Tradução e sumarização por LLM

**Fase:** 1 (MVP) · **Prioridade:** P0 · **Tier:** todos (Free limitado) · **Depende de:** 000, 010, 011 · **Status:** 📋 não iniciado

## Contexto

O cerne da proposta de valor transfronteiriça: um europeu lê um pregão brasileiro em inglês; um brasileiro lê um aviso alemão em português. Resumo e tradução numa só chamada de LLM, gerados **uma vez por (tender, idioma)** e reutilizados entre todos os clientes — o custo de LLM é restrição de produto.

## Detalhes técnicos

- **Modelo:** DeepSeek via OpenRouter — slug `deepseek/deepseek-v4-pro`. ✅ RESOLVIDO (12/06/2026): slug confirmado. Preço: $0,435/1M tokens input, $0,870/1M output. Contexto: 1,05M tokens. Fallback recomendado: `deepseek/deepseek-v4-flash` ($0,098/$0,196, mesmo contexto). Ver seção Resoluções para detalhes.
- **Cliente:** API do OpenRouter (formato compatível com Chat Completions). Modelo, fallback e parâmetros vêm de env (`OPENROUTER_API_KEY`, `LLM_MODEL`, `LLM_MODEL_FALLBACK`) — trocar de modelo não pode exigir mudança de código.
- **Economia:** os descontos de Batch API/prompt caching da Anthropic não se aplicam aqui. A economia vem de: (a) cache próprio por (tender, idioma) — resumo gerado nunca é regerado; (b) dedup entre clientes; (c) prompts enxutos. ✅ RESOLVIDO (12/06/2026): prompt caching via OpenRouter/DeepSeek: 60–80% possível mas não garantido por provedor — não contar no budget; desconto de lote não disponível para este modelo.
- **Fallback de fidelidade literal:** DeepL API Pro — US$5,49/mês + US$25/1M caracteres. Usar a **Text API** (o mínimo de 50.000 caracteres por arquivo aplica-se só à Document API).
- **Fallback de disponibilidade:** segundo modelo no OpenRouter (`LLM_MODEL_FALLBACK`) como rota de contingência para indisponibilidade do principal.
- Volume MVP estimado: ~200 resumos novos/dia ≈ 6.000/mês. Custo mensal estimado com preços verificados: ~$16,70/mês (Pro, ~2k tokens in/600 out por resumo). Reavaliar preço em ~30 dias antes do go-live (preço de lançamento pode ser promocional).

## Requisitos funcionais

1. **Pipeline assíncrono:** asset Dagster `summarize_tenders` consome tenders novos/atualizados que ainda não têm resumo no(s) idioma(s) demandado(s) e processa em **lotes com concorrência limitada** via OpenRouter (chunking + retry/backoff respeitando os rate limits verificados do modelo).
2. **Idiomas no MVP:** gerar `pt` e `en` para todo tender com `agreement_flag='covered'` ou `'check'`; demais tenders só sob demanda de perfil de cliente (lazy). `es` na fase 2.
3. **Saída estruturada** (JSON validado por schema compartilhado), gravada em `tender_summaries.summary`:
   ```json
   {
     "title": "...",                      // título traduzido
     "object": "...",                     // o que está sendo comprado, 2–4 frases
     "buyer": "...",
     "value": {"amount": null, "currency": null, "note": "orçamento sigiloso"},
     "deadlines": {"submission": "...", "opening": "..."},
     "eligibility_requirements": ["..."], // habilitação, certificações, exigências
     "local_quirks": ["..."],             // peculiaridades do mercado de origem relevantes ao leitor estrangeiro
     "uncertain_fields": ["value"]        // campos que o modelo não conseguiu confirmar no texto
   }
   ```
4. **Regra anti-alucinação (inegociável):** o prompt instrui o modelo a usar **apenas** o texto fornecido (metadados + texto do edital quando disponível); valores/datas ausentes ficam `null` e entram em `uncertain_fields`. A UI exibe esses campos como "não informado no aviso" — nunca inventa.
5. **Cache e versionamento:** chave (tender_id, lang); regerar apenas se o tender mudar materialmente (hash do conteúdo de entrada) ou se a versão do prompt mudar. Gravar `model` e versão do prompt.
6. **Guardrail de custo:** limite diário configurável de chamadas; ao atingir 80%, alertar; ao atingir 100%, pausar o asset (nunca estourar silenciosamente).
7. **Prompt em arquivo versionado** (`pipelines/prompts/summarize_v1.md`) com exemplos few-shot de 1 edital PNCP e 1 aviso TED; mudanças de prompt passam pelo `procurement-domain-reviewer`.

## Critérios de aceite

1. 20 tenders reais (10 PNCP, 10 TED) resumidos em pt e en; revisão humana/do domain-reviewer confirma: zero valores ou datas inventados (campos ausentes → `uncertain_fields`).
2. Resumo de um mesmo tender solicitado por 2 perfis distintos gera **uma** chamada de LLM (verificável em métricas).
3. Custo médio por resumo registrado em métrica; meta numérica definida e registrada nesta spec após a verificação do preço do modelo no OpenRouter (não assumir a meta antiga, que era de outro modelo).
4. Saída sempre valida contra o schema; falha de validação → retry com instrução corretiva → se persistir, marcar para revisão, não publicar.
5. Guardrail de custo demonstrado em teste (limite artificial baixo pausa o asset).

## Riscos / verificar antes de codar

- ✅ RESOLVIDO (12/06/2026): slug, preço, contexto e rate limits — ver seção Resoluções.
- ✅ RESOLVIDO (12/06/2026): suporte a JSON mode — confirmado (`json_object`); `json_schema` strict NÃO confirmado — usar validação zod/pydantic + retry corretivo no cliente.
- ⚠️ ADIADO (12/06/2026): qualidade em editais BR longos/escaneados — validar com 20 tenders reais (critério de aceite 1) antes de fixar a decisão de segmentação via Docling.
- Decisão em aberto: quando usar DeepL em vez do LLM (proposta: apenas para tradução literal de trechos exibidos lado a lado com o original, se essa feature for construída).

## Resoluções de verificação (12/06/2026)

Verificado em openrouter.ai em 12/06/2026.

### Slug e preços do modelo principal

- **Slug:** `deepseek/deepseek-v4-pro` ✅ confirmado.
- **Preço:** $0,435/1M tokens input · $0,870/1M tokens output.
- **Contexto:** 1,05M tokens.
- **Nota:** preço aparentemente promocional de lançamento — **reavaliar ~30 dias antes do go-live**.
- **Item:** ⚠️ VERIFICAR slug e preço → ✅ RESOLVIDO (12/06/2026)

### Fallback recomendado

`deepseek/deepseek-v4-flash`: $0,098/1M input · $0,196/1M output · mesmo contexto. Configurar como `LLM_MODEL_FALLBACK`.

### Custo estimado por resumo

~2.000 tokens input / 600 tokens output (estimativa): V4 Pro ~$0,00139/resumo; Flash ~$0,00031/resumo.
Volume MVP 6.000 resumos/mês com Pro: ~**$16,70/mês**. Meta de custo unitário a fixar como critério de aceite 3.

### JSON mode

`response_format: { type: "json_object" }` confirmado em ambos os modelos. Requisito: incluir a palavra "json" no prompt (obrigatório para ativar o modo).

`json_schema` strict (structured outputs) **NÃO confirmado** para DeepSeek via OpenRouter. Estratégia: usar `json_object` + validação zod/pydantic no cliente + retry corretivo se schema inválido.
- **Item:** ⚠️ VERIFICAR JSON mode → ✅ RESOLVIDO (12/06/2026)

### Fallback no OpenRouter

Parâmetro `models: ["deepseek/deepseek-v4-pro", "deepseek/deepseek-v4-flash"]` no Chat Completions (tenta em ordem; billing pelo modelo executado). **Não combinar** com endpoint `fallbacks` (Anthropic-style, incompatível).

### Rate limits no OpenRouter

Não publicados para contas pagas. Verificar dinamicamente via `GET https://openrouter.ai/api/v1/key`. Backoff desde o primeiro 429; começar com ≤10 chamadas concorrentes.
- **Item:** ⚠️ VERIFICAR rate limits → ✅ RESOLVIDO (12/06/2026): não publicados, verificar dinamicamente.

### Prompt caching

60–80% de cache hit possível mas não garantido por provedor. **Não incluir no budget de custo** — tratar como bônus se ocorrer.

### Fontes
- openrouter.ai (página do modelo, verificação direta em 12/06/2026)
- **Confiança:** alta (preços sujeitos a revisão pré-go-live)
