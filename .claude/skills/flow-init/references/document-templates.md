# Template do mapa do projeto

Estrutura obrigatória de `docs/flow/project-structure.md`: o mapa do que existe no projeto, o índice dos flows e a cobertura de testes por camada. Regras de comportamento (comandos a rodar, convenções, proibições) não entram aqui — são do `AGENTS.md` (contrato na seção 2.1 do guia).

Regras de frontmatter: `source_commit` é o hash curto de `git rev-parse --short HEAD`, `source_state` é `clean`/`dirty` conforme `git status --porcelain`, e ambos viram `not-available` fora de um repositório Git. Em atualização, preserve o `generated_at` original e renove `verified_at`.

---

## `project-structure.md`

```markdown
---
generated_at: YYYY-MM-DD
source_commit: abc1234
source_state: clean
verified_at: YYYY-MM-DD
status: current
---

# Estrutura do Projeto: [Nome do Projeto]

> **Resumo:** Uma frase descrevendo o que o projeto faz, qual stack utiliza e qual arquitetura adota.

## Stack e Tecnologias

| Elemento | Valor |
|----------|-------|
| Linguagem | [ex: Dart, TypeScript] |
| Framework | [ex: Flutter, Next.js] |
| Gerenciador de pacotes | [ex: pub, npm] |
| Principais dependências | [libs mais relevantes] |

## Arquitetura

[2–4 frases sobre a arquitetura adotada e como as camadas se comunicam. Use o vocabulário real do código — se usa "Cubit", escreva "Cubit".]

```
[Diagrama em texto, ex:]
Presentation → Domain ← Data
```

### Regras de dependência

- [Regra real encontrada, ex: "domain não importa data". Se não houver, omita esta subseção]

## Features

Índice das features e dos seus flows. `—` na coluna Flow significa que a feature ainda não foi documentada: invoque a skill `flow` para ela.

| Feature | Caminho principal | Descrição | Flow |
|---------|------------------|-----------|------|
| [feature] | `caminho/feature/` | Gatilho → camadas → resultado, em uma frase | [`feature.md`](feature.md) ou — |

## Camadas / Módulos Compartilhados

| Tipo | Caminho | Responsabilidade |
|------|---------|-----------------|
| [ex: Widgets, Serviços, Utils, Theme] | `caminho/` | ... |

## Configuração

| Componente | Arquivo | Responsabilidade |
|-----------|---------|-----------------|
| [ex: DI, Rotas, Bootstrap, Error handling] | `caminho/arquivo.ext` | ... |

_(Inclua apenas o que existe no projeto, com o vocabulário real.)_

## Testes

| Tipo | Onde fica | Infraestrutura |
|------|-----------|----------------|
| [ex: Unidade, Widget, Visual/golden, Integração] | `test/...` | [helpers, fakes, configuração, CI que roda] |

### Cobertura por camada

Uma linha por feature, uma coluna por camada que o projeto tem (as do perfil de stack, se houver). `✅` = existe teste que exercita a camada; `❌` = a camada existe e não tem teste; `n/a` = a feature não tem essa camada.

| Feature | [Camada 1] | [Camada 2] | [Camada N] |
|---------|-----------|-----------|-----------|
| [feature] | ✅ | ❌ | n/a |

**Lacunas:** [lista curta das `❌` que mais pesam, em ordem de risco. Se não houver, escreva "Nenhuma lacuna por camada".]

## Dependências Externas Principais

| Pacote | Versão | Uso no projeto |
|--------|--------|---------------|
| [pacote] | x.y.z | Para que é usado |

## Observações

[Padrões não óbvios, TODOs, inconsistências, pontos de atenção. Se não houver, omita.]
```

### Critérios do mapa

- **Inventário, não regra.** Se uma linha diz ao agente o que fazer ("sempre use X", "rode Y antes de Z"), ela pertence ao `AGENTS.md`.
- **A coluna Flow é a verdade sobre o que está documentado.** Ao criar, renomear ou arquivar um flow, atualize o índice no mesmo trabalho.
- **Cobertura por evidência.** `✅` só com arquivo de teste localizado; teste que só importa a classe sem exercitá-la não conta. Na dúvida, `❌` e explique em Observações.
