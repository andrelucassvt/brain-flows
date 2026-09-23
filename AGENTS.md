# Brain Flows

Marketplace/plugin de cinco skills em Markdown para desenvolvimento orientado por documentação, distribuído para Claude Code e Codex. Não é um app — não há código de aplicação para executar.

## Stack

- Skills em `SKILL.md` (frontmatter `name` + `description`)
- Automação em Bash (`sync-brain.sh`, `package-brain.sh`, `package-agent.sh`, `bump-brain.sh`)
- Manifestos JSON de plugin/marketplace para Claude e Codex
- Ferramentas externas: `git`, `rsync`, `mktemp`

## Estrutura

- `plugins/brain-flows/skills/` — fonte canônica das skills empacotadas no plugin
- `agents/brain-goal.md` — fonte neutra do procedimento do agente autônomo; `package-agent.sh` gera as três definições nativas completas
- `<skill>/references/` — templates longos e guias carregados sob demanda; `writing-plan`, `flow` e `flow-init` usam
- `.claude/skills/`, `.agents/skills/`, `.github/skills/` — espelhos por plataforma, idênticos entre si
- `plugins/brain-flows/.claude-plugin/plugin.json` e `.codex-plugin/plugin.json` — manifestos do plugin
- `.claude-plugin/marketplace.json` e `.agents/plugins/marketplace.json` — manifestos do marketplace
- `docs/flow/` — estrutura do projeto e flows individuais
- `submission/evals.json` — testes de acionamento das skills

## Agentes locais

- `.claude/agents/`, `.opencode/agents/` e `.codex/agents/` guardam definições nativas e completas dos agentes locais; elas não são empacotadas em `plugins/brain-flows/` nem instaladas via marketplace.
- O ciclo autônomo anterior `brainstorming → writing-plan → executing-plan` é dividido em dois agentes locais que declaram `permissionMode: bypassPermissions`; versões atuais do Claude Code só aplicam esse modo ao subagente quando a sessão principal já está nele:
  - `brain-agent-loop` (`model: opus`) cobre a metade de design — `brainstorming` + `writing-plan` — e entrega a execução ao segundo agente via ferramenta Agent, dentro do mesmo worktree.
  - `brain-agent-loop-exec` (`model: sonnet`) cobre a metade de execução — `executing-plan` — e fecha o ciclo com commit, push e Pull Request.
  - A divisão existe porque brainstorming/planejamento exigem comparar alternativas e julgamento (Opus), enquanto seguir um plano já decidido é execução mecânica (Sonnet, mais barato/rápido). Um único agente não pode trocar de modelo no meio da própria execução — a troca só é possível entre agentes distintos.
- Ambos ficam fora do plugin porque subagentes de plugin Claude Code ignoram `permissionMode`. Os clientes atuais do Codex aceitam agentes locais em `.codex/agents/*.toml`, mas subagentes herdam as permissões da sessão.
- O novo `brain-goal` conduz o ciclo completo sem as pausas de aprovação das skills em Claude Code, OpenCode e Codex. O texto de manutenção fica em `agents/brain-goal.md`; `bash package-agent.sh` gera os três arquivos nativos com o procedimento inteiro. Cada arquivo gerado funciona sem consultar arquivos das outras plataformas.
- Os agentes locais são sincronizados por `sync-brain.sh`: a lista `BRAIN_AGENTS` copia os arquivos de `.claude/agents/`, e `BRAIN_NATIVE_AGENTS` copia os arquivos de OpenCode e Codex. Nenhum passa por `plugins/brain-flows/`. Edite `agents/brain-goal.md`, gere as três definições e versione-as juntas.
- Os agentes não são espelhados em `.agents/skills/`, `.github/skills/` nem `plugins/brain-flows/skills/`, porque são configurações locais distintas das skills compartilhadas.
- Novos agentes locais com `permissionMode: bypassPermissions` seguem o mesmo padrão: adicionar a `BRAIN_AGENTS` em `sync-brain.sh`, viver só em `.claude/agents/`, nunca dentro de `plugins/brain-flows/`.

## Comandos

- `./sync-brain.sh` — baixa as skills do repositório-fonte e as instala em `.claude/skills/` e `.agents/skills/` (não toca em `.github/skills/`); também baixa os agentes locais (`BRAIN_AGENTS`) direto de `.claude/agents/` do repositório-fonte para `.claude/agents/`
- O mesmo sync instala as definições completas de `brain-goal` em `.opencode/agents/` e `.codex/agents/`.
- `bash package-agent.sh` — gera as três definições nativas e autossuficientes de `brain-goal` a partir de `agents/brain-goal.md`.
- `./package-brain.sh` — distribui `.claude/skills/` para `.agents/skills/`, `.github/skills/` e `plugins/brain-flows/skills/`. É o único caminho que atualiza `.github/skills/`, que não faz parte do `sync-brain.sh`
- `./bump-brain.sh <versão>` — atualiza a versão nos cinco `SKILL.md` e nos dois `plugin.json`, com conferência de divergência; `package-brain.sh` aborta se divergirem
- `claude plugin validate .` e `claude plugin validate ./plugins/brain-flows` — validam no Claude Code
- `codex plugin marketplace add "$PWD"` — valida no Codex

## Convenções

- As cinco skills são fixas: `brainstorming`, `flow`, `flow-init`, `writing-plan`, `executing-plan`. Adicionar/remover exige atualizar a lista `BRAIN_SKILLS` em ambos os scripts.
- Edite as skills em `.claude/skills/<skill>/` e depois rode `./package-brain.sh` para propagar à fonte canônica; nunca edite só um dos espelhos.
- `SKILL.md` guarda o fluxo de decisão e uma tabela de "quando ler cada referência"; template obrigatório, tabela por stack ou guia longo vai para `references/` e é lido só no passo que precisa dele. Uma regra tem um único lugar canônico — não repita a mesma instrução no `SKILL.md` e na referência.
- Forma da instrução segue o tipo de falha: regra conhecida que se pula sob pressão → proibição + tabela de racionalização + sinais vermelhos; saída com formato errado → recipe positiva (o que a saída **é**, partes em ordem), nunca lista de proibições; elemento omitido → campo obrigatório no template; comportamento condicional → condicional sobre predicado observável. Cláusula de nuance ("não X, a menos que…") degrada a recipe — exceção real vira condicional própria. Empate vai para o texto mais curto.
- Corte de bytes precisa de destino: conteúdo que rebate uma racionalização, ao ser cortado, vira linha de rubrica ou de tabela — nunca exclusão pura. Antes de cortar proibição de composição, micro-testar: 5 amostras com e sem a frase, contra um pedido pequeno, lendo cada saída à mão.
- Versão via `./bump-brain.sh <versão>` — nunca edite os sete campos à mão; o `package-brain.sh` aborta se divergirem.
- Registre mudanças relevantes em `CHANGELOG.md`.
- Idioma da documentação e das skills: Português (Brasil).

## Gotchas

- `rsync --delete` nos scripts espelha exatamente: arquivos removidos na fonte somem nos destinos.
- `sync-brain.sh` se auto-atualiza e reexecuta se detectar uma versão nova no repositório-fonte antes de sincronizar.
- Neste repositório, `SOURCE_REPO` aponta por padrão para o próprio `brain-flows` (dogfooding).
- O `.gitignore` ignora `.sync-brain.sh` (com ponto inicial), não o `sync-brain.sh` versionado.

## Não fazer

- Não edite apenas um dos diretórios de skills (`.claude`/`.agents`/`.github`/`plugins`) — eles devem ficar idênticos.
- Não altere versões nos manifestos sem também atualizar o `CHANGELOG.md`.
- Não introduza sintaxe exclusiva de plataforma nas instruções compartilhadas das skills.

## 📖 Documentação de Flows

Para qualquer feature ou fluxo, verifique a pasta `./docs/flow/`: leia os títulos dos arquivos `.md` disponíveis e, se algum for relevante para a tarefa atual, leia-o antes de implementar ou debugar. Invoque a skill `flow` para criar ou atualizar flows individuais.

`docs/flow/` documenta conhecimento estrutural durável do repositório — não é substituto da memória automática do agente, que guarda contexto de sessão e preferências do usuário. Não duplique um no outro.

## 🧪 Teste funcional

Após implementar, não execute o projeto para validar o resultado (rodar o app, emulador/simulador, dispositivo físico, servidor local, screenshots ou interação simulada). Teste funcional/visual é responsabilidade do usuário.

- Limite a verificação a análise estática, build/compile e testes automatizados
- Ao concluir, liste objetivamente o que o usuário deve testar manualmente
- Não pergunte se deve executar o projeto — só faça isso se o usuário pedir explicitamente
</content>
