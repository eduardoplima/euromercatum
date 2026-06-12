# Spec 091 — Guia de elegibilidade documental cross-border

**Fase:** 2 · **Prioridade:** P2 · **Tier:** Pro+ · **Depende de:** 050; conteúdo revisado pelo domain-reviewer · **Status:** 📋 não iniciado

## Contexto

A "gestão de documentos/certidões" dos incumbentes domésticos vira, aqui, **conteúdo estruturado de elegibilidade cross-border**: o que uma empresa europeia precisa para licitar no Brasil e o que uma brasileira precisa na UE. Substitui a assessoria jurídica humana (fora de escopo) por conteúdo + parcerias de referral com escritórios.

## Base de domínio (verificada nos relatórios; revisar contra as normas vigentes)

**UE → Brasil:**
- Desde 2020 (IN SEGES 3/2018, redação da IN 10/2020), empresa estrangeira **sem funcionamento no Brasil** pode se cadastrar no **SICAF** com identificador específico (base DUNS Number/TIN), **sem CNPJ**.
- CNPJ e representante legal só na **assinatura do contrato**, não antes.
- Tradução livre no cadastro; **juramentada + apostilamento/consularização** só se vencer.
- Certificado digital **ICP-Brasil** exigido para acesso aos sistemas; licitações federais no Compras.gov.br.

**Brasil → UE:**
- **ESPD** (autodeclaração eletrônica) obrigatório acima dos thresholds; o serviço central da Comissão foi desligado em 2019 → usar serviços **ESPD nacionais** de cada Estado-membro.
- **eIDAS:** muitos Estados-membros exigem **assinatura eletrônica qualificada (QES)**; QES de um Estado-membro vale em todos (Art. 25).
- **e-Certis** para mapear evidências/certidões equivalentes por país; cada Estado-membro tem sua plataforma além do TED (BOAMP/FR, DTVP/DE, TenderNed/NL…).

## Requisitos funcionais

1. **Conteúdo em `content/` (MDX), versionado em git**, com frontmatter (título, direção, país, data de revisão, fontes primárias). Estrutura: 1 guia-mestre por direção + páginas por Estado-membro (UE) conforme demanda dos clientes (começar por DE, FR, PT, NL, ES).
2. **Formato por guia:** pré-requisitos → passo a passo → documentos exigidos → prazos típicos → erros comuns → fontes primárias (links para a norma, não para blogs).
3. **Checklist interativa por tender:** no detalhe do tender, bloco "o que você precisa para participar" derivado do guia da direção/país — itens marcáveis pelo usuário (estado salvo por org). Sem upload/gestão de documentos (fora de escopo: isso seria gestão de proposta).
4. **Disclaimer e referral:** todo guia abre com "informativo, não é aconselhamento jurídico" e fecha com bloco de parceiros (escritórios/câmaras) — estrutura de referral preparada (slots configuráveis), parcerias em si são GTM, não código.
5. **Revisão obrigatória:** nenhuma página publica sem aprovação do `procurement-domain-reviewer`; cada página exibe "revisado em {data}" e entra numa rotina de re-revisão semestral (lembrete automático).
6. **i18n:** cada guia em PT e EN (o leitor da direção UE→BR lê em EN; BR→UE em PT).

## Critérios de aceite

1. Guia UE→Brasil completo (SICAF/ICP-Brasil/traduções/CNPJ-na-assinatura) publicado em EN e PT, com toda afirmação normativa citando a fonte primária.
2. Guia BR→UE (ESPD/eIDAS/e-Certis) + 2 páginas-país publicados.
3. Checklist aparece no detalhe de um tender `covered` e persiste estado por org.
4. Aprovação registrada do `procurement-domain-reviewer` em cada página (frontmatter `reviewed_by/at`).
5. Gating Pro+ na checklist (guias-mestre podem ser públicos para SEO — decidir e registrar).

## Riscos / verificar antes de codar

- ⚠️ VERIFICAR: vigência atual das INs citadas (SEGES 3/2018, 10/2020 — e se a IN 73/2022 ou normas posteriores alteraram algo relevante ao cadastro estrangeiro) direto nas fontes oficiais antes de publicar.
- Conteúdo normativo envelhece: a rotina de re-revisão do item 5 é requisito, não nice-to-have.
