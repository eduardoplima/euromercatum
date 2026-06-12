# Spec 060 — Matching semântico (embeddings + pgvector)

**Fase:** 2 · **Prioridade:** P1 · **Tier:** Pro+ · **Depende de:** 000, 010, 011 · **Status:** 📋 não iniciado

## Contexto

Palavras-chave falham no domínio: "gêneros alimentícios" vs "merenda escolar" vs "school catering". Embeddings multilíngues colocam PT/EN/ES no mesmo espaço vetorial e permitem que um perfil de empresa em inglês encontre pregões em português — diferencial do tier Pro.

## Requisitos funcionais

1. **Serviço de embeddings self-hosted** no Hetzner (custo marginal ~zero): candidatos **BGE-M3** e **multilingual-e5**. A escolha sai de um **A/B com editais reais** (ver aceite 1), não de benchmark genérico. Endpoint interno HTTP simples; dimensão e modelo registrados por vetor.
2. **O que embedar:** por tender, `title + description` (+ campo `object` do resumo quando existir, por ser texto limpo). Coluna `embedding vector(D)` em tabela `tender_embeddings` (tender_id, model, embedding) — separada de `tenders` para permitir troca de modelo sem migração destrutiva.
3. **Perfil semântico do cliente:** texto livre ("o que sua empresa vende", multilinha, no idioma do cliente) + opcionalmente o conteúdo do site → embedding do perfil. Recalculado quando o texto muda.
4. **Busca:** cosine top-k via pgvector (índice HNSW; fallback IVFFlat se RAM apertar) **combinada com filtros estruturados** (país, valor, flag) — o filtro SQL restringe, o vetor ranqueia.
5. **Integração com buscas salvas:** busca salva ganha modo "semântico" (perfil) além do modo "filtros" (spec 030); digests passam a aceitar ambos.
6. **Feedback de relevância:** 👍/👎 por item no digest e no app, gravado em `match_feedback` — insumo para calibrar threshold de similaridade e, depois, re-ranking.
7. **Threshold de corte** configurável por busca (padrão derivado do A/B); abaixo do corte não entra em digest (precisão > recall em alertas).

## Critérios de aceite

1. **A/B documentado:** conjunto de avaliação com ≥100 pares (perfil de empresa → tender relevante/irrelevante) rotulados manualmente (PNCP e TED, PT/EN); reportar precision@10 e MRR para BGE-M3 vs multilingual-e5; escolha registrada nesta spec com os números.
2. Consulta semântica com filtros responde < 500ms p95 com ≥500k vetores (testar com volume sintético).
3. Caso canônico passa: perfil em inglês "school meal catering services" recupera tender PNCP de "aquisição de gêneros alimentícios para merenda escolar" no top-10.
4. Troca de modelo de embedding é possível sem downtime (recálculo em background, cutover por coluna `model`).
5. Feedback 👍/👎 persiste e aparece em métrica semanal de qualidade de matching.

## Riscos / verificar antes de codar

- ⚠️ VERIFICAR: requisitos de RAM/CPU dos modelos candidatos no VPS atual; se inviável, plano B é API gerenciada (OpenAI text-embedding-3 ou Voyage) — decidir pelo custo no volume real e registrar.
- ⚠️ VERIFICAR: parâmetros HNSW adequados (m, ef_construction) para o volume projetado — medir, não chutar.
- Risco de produto: matching semântico sem corte bem calibrado gera digest ruidoso e churn; lançar para um grupo beta antes de geral.
