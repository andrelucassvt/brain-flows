# Brain Flows

Marketplace/plugin de três skills em Markdown — `flow` e `flow-init`, para documentar flows de features e orientar agentes por meio do `AGENTS.md`, e `orquestrador`, para dividir trabalho entre modelos no Claude Code —, distribuído para Claude Code e Codex. Não é um app — não há código de aplicação para executar.

## Stack

- Skills em `SKILL.md` (frontmatter `name` + `description`)
- Automação em Bash (`sync-brain.sh`, `package-brain.sh`, `bump-brain.sh`)
- Manifestos JSON de plugin/marketplace para Claude e Codex
- Ferramentas externas: `git`, `rsync`, `mktemp`

## Estrutura

- `.claude/skills/` — fonte de edição das skills
- `.claude/agents/` — fonte dos subagentes `orq-*` da skill `orquestrador`; cópia distribuível em `plugins/brain-flows/agents/`
- `plugins/brain-flows/skills/` — pasta distribuível empacotada no plugin
- `.agents/skills/`, `.github/skills/` — espelhos por plataforma, idênticos a `.claude/skills/`
- `<skill>/references/` — templates e guia carregados sob demanda
- `flow-init/references/guide-project-instructions.md` — guia, contrato `AGENTS.md` × mapa e blocos obrigatórios do `AGENTS.md` que o `flow-init` gera no projeto de destino
- `flow-init/references/stacks/` — perfis por stack (hoje `flutter.md`): o que coletar a mais, colunas de cobertura por camada e blocos extras do `AGENTS.md`. Novo stack = novo arquivo aqui e uma linha em "Perfis disponíveis" no `SKILL.md`
- `plugins/brain-flows/.claude-plugin/plugin.json` e `.codex-plugin/plugin.json` — manifestos do plugin
- `.claude-plugin/marketplace.json` e `.agents/plugins/marketplace.json` — manifestos do marketplace
- `docs/flow/` — estrutura do projeto e flows individuais
- `submission/evals.json` — testes de acionamento das skills

## Como os flows chegam ao agente

O consumo dos flows não depende de skill. O `flow-init` anexa ao `AGENTS.md` do projeto de destino o bloco "📖 Documentação de Flows" (seção 4.1 do guia), que manda o agente ler os `**Resumo:**` antes de cada tarefa, atualizar o flow da feature alterada e invocar `flow` para features sem flow. Mudar esse comportamento é editar o bloco no guia — não criar skill nova.

## Comandos

- `./sync-brain.sh` — baixa as skills do repositório-fonte e as instala em `.claude/skills/` e `.agents/skills/`, e os subagentes `orq-*` em `.claude/agents/` (não toca em `.github/skills/`); também remove do consumidor as skills e agentes descontinuados (`LEGACY_SKILLS`, `LEGACY_AGENT_FILES`)
- `./package-brain.sh` — distribui `.claude/skills/` para `.agents/skills/`, `.github/skills/` e `plugins/brain-flows/skills/`, e `.claude/agents/orq-*` para `plugins/brain-flows/agents/`. É o único caminho que atualiza `.github/skills/`
- `./bump-brain.sh <versão>` — atualiza a versão nos três `SKILL.md` e nos dois `plugin.json`, com conferência de divergência; `package-brain.sh` aborta se divergirem
- `claude plugin validate .` e `claude plugin validate ./plugins/brain-flows` — validam no Claude Code
- `codex plugin marketplace add "$PWD"` — valida no Codex

## Convenções

- As skills são fixas: `flow`, `flow-init` e `orquestrador`. Adicionar/remover exige atualizar `BRAIN_SKILLS` nos três scripts (e `BRAIN_AGENTS` em `sync-brain.sh` e `package-brain.sh`, para subagentes); uma skill removida entra em `LEGACY_SKILLS` do `sync-brain.sh`.
- Edite as skills em `.claude/skills/<skill>/` e depois rode `./package-brain.sh`; nunca edite só um dos espelhos.
- `SKILL.md` guarda o fluxo de decisão e uma tabela de "quando ler cada referência"; template obrigatório ou guia longo vai para `references/` e é lido só no passo que precisa dele. Uma regra tem um único lugar canônico — não repita a mesma instrução no `SKILL.md` e na referência.
- Forma da instrução segue o tipo de falha: regra conhecida que se pula sob pressão → proibição + tabela de racionalização + sinais vermelhos; saída com formato errado → recipe positiva (o que a saída **é**, partes em ordem), nunca lista de proibições; elemento omitido → campo obrigatório no template; comportamento condicional → condicional sobre predicado observável. Cláusula de nuance ("não X, a menos que…") degrada a recipe — exceção real vira condicional própria. Empate vai para o texto mais curto.
- Corte de bytes precisa de destino: conteúdo que rebate uma racionalização, ao ser cortado, vira linha de rubrica ou de tabela — nunca exclusão pura. Antes de cortar proibição de composição, micro-testar: 5 amostras com e sem a frase, contra um pedido pequeno, lendo cada saída à mão.
- Versão via `./bump-brain.sh <versão>` — nunca edite os cinco campos à mão.
- Registre mudanças relevantes em `CHANGELOG.md`.
- Idioma da documentação e das skills: Português (Brasil).

## Gotchas

- `rsync --delete` nos scripts espelha exatamente: arquivos e skills removidos na fonte somem nos destinos.
- `sync-brain.sh` se sobrescreve e reexecuta sempre que a cópia no repositório-fonte difere da local — inclusive quando a local tem edições não publicadas. Neste repositório isso, somado ao `rsync --delete`, substitui `sync-brain.sh` e `.claude/skills/` pelo conteúdo de `main`: publique as edições antes de rodá-lo.
- Neste repositório, `SOURCE_REPO` aponta por padrão para o próprio `brain-flows` (dogfooding).
- O `.gitignore` ignora `.sync-brain.sh` (com ponto inicial), não o `sync-brain.sh` versionado.

## Não fazer

- Não edite apenas um dos diretórios de skills (`.claude`/`.agents`/`.github`/`plugins`) — eles devem ficar idênticos.
- Não altere versões nos manifestos sem também atualizar o `CHANGELOG.md`.
- Não introduza sintaxe exclusiva de plataforma nas instruções compartilhadas das skills nem nos blocos que o `flow-init` grava no `AGENTS.md`. A exceção é `orquestrador`, que só se aplica ao Claude Code e diz isso no próprio texto.

## 📖 Documentação de Flows

`./docs/flow/` documenta como cada feature funciona de ponta a ponta — arquivos, ordem de chamada e regras de negócio. `project-structure.md` é a visão geral do projeto.

- **Antes de implementar ou debugar:** leia a linha `**Resumo:**` de cada `.md` em `./docs/flow/` e abra por inteiro os relevantes para a tarefa.
- **Depois de alterar uma feature documentada:** atualize o flow dela no mesmo trabalho — arquivos, passo a passo, regras e frontmatter (`verified_at`, `source_commit`, `source_state`). Mudança de stack, estrutura ou comandos atualiza `project-structure.md`.
- **Feature nova ou sem flow:** invoque a skill `flow` para documentá-la.

`docs/flow/` documenta conhecimento estrutural durável do repositório — não é substituto da memória automática do agente, que guarda contexto de sessão e preferências do usuário. Não duplique um no outro.

## 🧪 Teste funcional

Após implementar, não execute o projeto para validar o resultado (rodar o app, emulador/simulador, dispositivo físico, servidor local, screenshots ou interação simulada). Teste funcional/visual é responsabilidade do usuário.

- Limite a verificação a análise estática, build/compile e testes automatizados
- Ao concluir, liste objetivamente o que o usuário deve testar manualmente
- Não pergunte se deve executar o projeto — só faça isso se o usuário pedir explicitamente
