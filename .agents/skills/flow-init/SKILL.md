---
name: flow-init
description: Analisa o projeto inteiro e inicializa a pasta ./docs/flow/ com o mapa do projeto (project-structure.md, que também é o índice dos flows e da cobertura de testes) e, opcionalmente, flows individuais de cada feature; depois gera o AGENTS.md com as regras de trabalho do projeto. Use quando o usuário pedir "inicializar flows", "criar flows do projeto", "mapear o projeto inteiro", "documentar a estrutura do projeto", "gerar todos os flows", "flow-init", "criar mapa do projeto", "gerar o AGENTS.md", ou qualquer pedido de visão documental completa de um projeto antes de começar a trabalhar nele.
license: MIT
metadata:
  version: "3.0.0"
---

# Flow Init

## O que esta skill faz

Varre o repositório e produz dois documentos com papéis que não se sobrepõem, mais os flows opcionais:

| Documento | Papel | Quando o agente lê |
|-----------|-------|--------------------|
| `AGENTS.md` | **Como trabalhar aqui** — comandos, convenções, proibições, definição de pronto | Toda sessão (carregado automaticamente) |
| `docs/flow/project-structure.md` | **O que existe aqui** — arquitetura, features, índice dos flows, cobertura de testes | Sob demanda, antes de tarefas que precisam do mapa |
| `docs/flow/<feature>.md` | **Como uma feature funciona** de ponta a ponta | Sob demanda, escolhido pelo `**Resumo:**` |

Cada fato tem um único lugar. Inventário (features, dependências, camadas) vai para o mapa; regra de comportamento (o que fazer, o que não fazer, como verificar) vai para o `AGENTS.md`. O `AGENTS.md` aponta para o mapa em vez de repeti-lo — assim os dois não envelhecem juntos com a mesma informação errada.

### Referências

Resolvidas a partir do diretório desta skill. Leia cada uma no momento indicado, não antes:

| Arquivo | Quando ler |
|---------|-----------|
| `references/stacks/<stack>.md` | No passo 1, se existir perfil para o stack detectado — ele acrescenta itens a coletar, seções ao mapa e blocos ao `AGENTS.md` |
| `references/document-templates.md` | No passo 2, antes de escrever o mapa |
| `references/guide-project-instructions.md` | No passo 5, antes de gerar `AGENTS.md` — contrato com o mapa, template, blocos obrigatórios e checklist |

Perfis disponíveis: `flutter` (manifesto `pubspec.yaml` com `sdk: flutter`).

---

## Fluxo de Execução

### Passo 1 — Detectar o stack e varrer o projeto

Não invente arquivos nem suponha estruturas — mapeie o código real.

**1a — Stack:** localize o manifesto de dependências (`pubspec.yaml`, `package.json`, `pyproject.toml`/`requirements.txt`, `go.mod`, `Cargo.toml`, `pom.xml`/`build.gradle`, `Gemfile`, `*.csproj`, `composer.json`…) e extraia nome, versão e dependências principais. Se houver perfil em `references/stacks/` para esse stack, leia-o agora e siga o que ele acrescenta a cada passo.

**1b — Estrutura:** mapeie ponto de entrada (`main.*`, `index.*`, `cmd/`), rotas, DI (`injector`, `container`, `locator`, `di`, `module`), bootstrap, features de primeiro nível, código compartilhado e temas/estilos.

**1c — Testes:** mapeie onde ficam os testes, que tipos existem (unidade, widget/componente, visual, integração, E2E), os comandos que os executam (scripts, CI, `Makefile`) e, por feature, quais camadas têm teste. A evidência é o arquivo de teste existir e exercitar a camada — não o nome da pasta.

**1d — Origem:** execute `git rev-parse --short HEAD` e `git status --porcelain` quando Git estiver disponível, para preencher `source_commit` e `source_state`.

---

### Passo 2 — Criar `docs/flow/project-structure.md`

Crie sempre (`mkdir -p ./docs/flow`). Se o arquivo já existir, pergunte se deve atualizar ou regenerar antes de continuar.

Siga o template de `references/document-templates.md`, preenchido com o que você descobriu no Passo 1. A tabela de Features é também o índice dos flows: a coluna **Flow** aponta para `<feature>.md` ou fica `—` enquanto ele não existir.

Se existir um `docs/flow/flow-suggestions.md` de versões anteriores, absorva as features dele na tabela de Features (coluna Flow `—`) e remova o arquivo, avisando o usuário: o índice substitui a lista de sugestões.

---

### Passo 3 — Perguntar sobre flows individuais

Exiba `Features detectadas: [feature-1], [feature-2], ...` e informe que `./docs/flow/project-structure.md` foi criado. Pergunte se deseja flows completos de todas as features agora. **Sim** segue para o Passo 4; **Não** pula para o Passo 5 — as features sem flow já estão listadas no índice com `—`. Aguarde a resposta.

---

### Passo 4 — Criar flows individuais

Se houver subagentes, delegue em paralelo as features cujos arquivos não se sobrepõem e que são grandes o bastante para compensar a leitura inicial do subagente; documente você mesmo as pequenas ou as que compartilham arquivos. Cada subagente recebe a feature, os arquivos do Passo 1 que a compõem e o caminho `docs/flow/<feature>.md`, invoca `flow`, salva só esse arquivo — sem tocar em `project-structure.md` — e devolve caminho, `status` e a cobertura por camada encontrada; a thread lista o resultado. Sem subagentes, gere um flow por vez. Em ambos os modos, cada flow segue exatamente o template/processo de `flow`, referencia só arquivos reais e passa pelas duas checagens dessa skill.

Ao final, preencha a coluna **Flow** do índice com o arquivo de cada flow gerado e informe quantidade e caminhos.

---

### Passo 5 — Gerar as instruções compartilhadas

- **`AGENTS.md` é o arquivo canônico:** regras completas e compartilhadas do projeto, para qualquer plataforma.
- **`CLAUDE.md` é a ponte para o Claude Code:** importa o canônico com `@AGENTS.md`.

Antes de substituir arquivos, leia os existentes. As regras de preservação e de linguagem neutra estão no guia.

**5a — Guia:** leia `references/guide-project-instructions.md` e aplique o contrato com o mapa (seção 2.1): nada de inventário no `AGENTS.md`.

**5b — `AGENTS.md`:** gere pelo template enxuto (seção 4), usando o Passo 1, anexe os blocos obrigatórios (4.1) e os blocos do perfil de stack, se houver (4.2), e aplique o checklist (7).

**5c — Ponte:** crie ou valide `CLAUDE.md` conforme a seção 2 do guia.

---

### Passo 6 — Autorrevisar a documentação

Antes de finalizar, confronte cada documento com o repositório: caminhos, features, dependências, comandos, testes e vocabulário devem ter evidência; não pode haver placeholders; `source_commit`, `source_state` e `verified_at` devem refletir a revisão; preserve `generated_at` e customizações; nenhum fato aparece no `AGENTS.md` e no mapa ao mesmo tempo; `AGENTS.md` deve ser compartilhável; `CLAUDE.md` deve começar com `@AGENTS.md` ou ser link válido, sem duplicação.

Use `status: current` somente nos documentos que passaram por essa revisão. Se uma referência não puder ser confirmada, explique a limitação em **Observações** e marque o documento como `possibly-stale`. Use `draft` para documento incompleto e `archived` apenas por decisão explícita do usuário.

Flows do Passo 4 também passam pela checklist de autorrevisão e pelos critérios de utilidade de `flow`; só então recebem `status: current`.

---

## Regras de Qualidade

**Regras:** liste features como módulos distintos. Não modifique código: apenas `docs/flow/`, `AGENTS.md` e a ponte `CLAUDE.md`. Lacunas de teste encontradas vão para o mapa e para o relatório final — corrigi-las é uma tarefa à parte, que o usuário decide.

---

## Ao finalizar

Informe: quais arquivos foram criados em `./docs/flow/`, o status de verificação de cada um, as principais lacunas da cobertura de testes por camada, que `AGENTS.md` foi reescrito com base no guia — incluindo o bloco que faz o agente consultar e atualizar os flows em toda tarefa e os blocos do perfil de stack aplicado —, o estado da ponte `CLAUDE.md`, e como invocar a skill `flow` para documentar features novas.
