# Spec 020 — Tradução e sumarização por LLM

**Fase:** 1 (MVP) · **Prioridade:** P0 · **Tier:** todos (Free limitado) · **Depende de:** 000, 010, 011 · **Status:** 📋 não iniciado

## Contexto

O cerne da proposta de valor transfronteiriça: um europeu lê um pregão brasileiro em inglês; um brasileiro lê um aviso alemão em português. Resumo e tradução numa só chamada de LLM, gerados **uma vez por (tender, idioma)** e reutilizados entre todos os clientes — o custo de LLM é restrição de produto.

## Detalhes técnicos

- **Modelo:** DeepSeek via OpenRouter — slug indicado pelo fundador: `deepseek/deepseek-v4-pro`. ⚠️ VERIFICAR (bloqueante para a primeira chamada): slug exato, preço por Mtok (input/output), janela de contexto e rate limits na página do modelo em openrouter.ai — o modelo é posterior ao conhecimento de quem redigiu esta spec; nenhum número de custo deve ser assumido sem essa verificação, e os valores verificados devem ser registrados aqui.
- **Cliente:** API do OpenRouter (formato compatível com Chat Completions). Modelo, fallback e parâmetros vêm de env (`OPENROUTER_API_KEY`, `LLM_MODEL`, `LLM_MODEL_FALLBACK`) — trocar de modelo não pode exigir mudança de código.
- **Economia:** os descontos de Batch API/prompt caching da Anthropic não se aplicam aqui. A economia vem de: (a) cache próprio por (tender, idioma) — resumo gerado nunca é regerado; (b) dedup entre clientes; (c) prompts enxutos. ⚠️ VERIFICAR se o OpenRouter/provedor expõe cache de prompt ou desconto de lote para este modelo; se sim, registrar e usar.
- **Fallback de fidelidade literal:** DeepL API Pro — US$5,49/mês + US$25/1M caracteres. Usar a **Text API** (o mínimo de 50.000 caracteres por arquivo aplica-se só à Document API).
- **Fallback de disponibilidade:** segundo modelo no OpenRouter (`LLM_MODEL_FALLBACK`) como rota de contingência para indisponibilidade do principal.
- Volume MVP estimado: ~200 resumos novos/dia ≈ 6.000/mês. Custo mensal: recalcular com o preço verificado do modelo (a estimativa anterior de ~US$42/mês baseava-se em outro modelo e foi descartada).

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

- ⚠️ VERIFICAR (bloqueante): slug `deepseek/deepseek-v4-pro`, preço, janela de contexto e rate limits em openrouter.ai/models; registrar os números nesta spec antes da primeira chamada.
- ⚠️ VERIFICAR: suporte do modelo a saída JSON estruturada confiável (json mode / structured outputs via OpenRouter); se fraco, compensar reforçando a validação de schema + retry corretivo (item 4) e considerar o fallback.
- ⚠️ VERIFICAR: qualidade do modelo escolhido em editais BR longos/escaneados — se insuficiente, testar enviar só seções extraídas (objeto/habilitação/prazos via Docling) em vez do documento inteiro e/ou acionar `LLM_MODEL_FALLBACK`; registrar a decisão.
- Decisão em aberto: quando usar DeepL em vez do LLM (proposta: apenas para tradução literal de trechos exibidos lado a lado com o original, se essa feature for construída).
