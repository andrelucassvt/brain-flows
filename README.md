# Brain Flows

Living documentation of how each feature works, so the agent understands the project before changing code.

Brain Flows maps your project and its features into Markdown files in `docs/flow/` and writes a rule into `AGENTS.md` that makes any agent read those files before a task and keep them updated after it. No extra skill is needed to consume the documentation — the instruction lives where every agent already looks.

## Why use it?

Agents start each task without memory of how the project fits together. They either reread large parts of the codebase or miss an important rule, dependency, or file. Flows are a versioned snapshot of each feature's real path through the code, so the agent can find the relevant context by reading a one-line summary per file.

In practice, it helps you:

- understand a project without rereading the entire codebase for every task;
- document the complete path of a feature;
- keep documentation aligned with the code, because the agent updates the affected flow as part of the change.

## How it works

### 1. Understand the project with `flow-init`

Use it once when you begin working on a project that does not yet have any flows.

`flow-init` analyzes the repository's actual structure and creates `docs/flow/project-structure.md` — the project map: stack, architecture, modules, configuration, per-layer test coverage, and a features table that doubles as the index of flows (features without a flow are marked `—`). It can also generate the individual flows right away. When the stack has a profile in `flow-init/references/stacks/` (currently Flutter), it also maps the stack's test layers and adds its definition-of-done block to `AGENTS.md`. When subagents are available, it generates one feature flow per subagent in parallel; without them, it falls back to sequential generation.

Finally, it writes `AGENTS.md` (and a `CLAUDE.md` containing `@AGENTS.md`) with a **flow documentation block** that tells the agent to:

- read the `**Resumo:**` line of each file in `docs/flow/` before implementing or debugging, and open the relevant ones;
- update the flow of any documented feature it changes, in the same piece of work;
- invoke the `flow` skill to document a new feature that has no flow.

`AGENTS.md` and `project-structure.md` never repeat each other. `AGENTS.md` says **how to work here** (commands, conventions, definition of done) and is loaded in every session; the map says **what exists here** (features, flows index, dependencies, test coverage) and is read on demand. `AGENTS.md` points to the map instead of copying it, so the two cannot drift apart.

```text
Use flow-init to map this project.
```

### 2. Map features with `flow`

A flow is a snapshot of how a feature works from end to end.

The `flow` skill follows the actual path through the code—for example, from the UI to state, domain, repository, API, or database—and records it in `docs/flow/<name>.md`. It scans directly, and hands the scan to a read-only subagent only when the flow spans enough layers or files to repay the subagent's start-up reading:

- the execution order;
- the files and responsibilities involved;
- the business rules;
- existing alternative paths and errors;
- relevant external dependencies.

```text
Map the login flow for this project.
```

## Overview

```text
flow-init ──> docs/flow/project-structure.md ──> feature flows (flow)
          └─> AGENTS.md flow block ──> every task: read summaries → work → update flow
```

```text
docs/
└── flow/
    ├── project-structure.md
    └── login.md
```

## Which skill should I use?

| When you need to... | Use |
|---|---|
| Map the entire project for the first time and set up `AGENTS.md` | `flow-init` |
| Understand or document a single feature | `flow` |
| Split a large job across models (Claude Code only) | `orquestrador` |

## Model orchestration with `orquestrador`

Claude Code only. With the session on Opus (`/model opus`), Opus plans, decides, and integrates; subagents read volume and execute closed pieces. The skill first decides whether delegating is worth it, and does small or dependent work directly.

| Subagent | Model | Role |
|---|---|---|
| `orq-leitor` | Haiku | Search, read logs, run tests, and report; does not edit |
| `orq-implementador` | Sonnet | Implement a piece with a closed spec and a verification command |
| `orq-especialista` | Opus | Hard, isolated problem or independent review |

A hook blocks Fable and stops another model from taking command once the skill is active. The session-model check requires Claude Code 2.1.345 or later. Sources, decisions, and limits are in [the study](docs/estudo-orquestrador-modelos.md) (Portuguese).

```text
/brain-flows:orquestrador <work to orchestrate>
```

## Installation in Claude Code

```text
/plugin marketplace add andrelucassvt/brain-flows
/plugin install brain-flows@brain-flows
/reload-plugins
```

Invoke the skills with `/brain-flows:flow-init`, `/brain-flows:flow`, or `/brain-flows:orquestrador`.

## Installation in Codex

```bash
codex plugin marketplace add andrelucassvt/brain-flows
```

In the Codex CLI or IDE, type `$` to select a skill or explicitly mention its name in the prompt. In the app, open the Plugins directory, select the **Brain Flows** marketplace, and install the **Brain Flows** plugin.

## Instalação no OpenCode

Execute `./sync-brain.sh` na raiz do projeto consumidor. O OpenCode descobre as skills em `.claude/skills/` ou `.agents/skills/`.

## Upgrading from 2.x

Version 3.0.0 removes the `brainstorming`, `writing-plan`, and `executing-plan` skills and the local agents `brain-agent-loop`, `brain-agent-loop-exec`, and `brain-goal`. Running `./sync-brain.sh` deletes those skills from `.claude/skills/` and `.agents/skills/` and those agent files from `.claude/agents/`, `.opencode/agents/`, and `.codex/agents/`. Existing plans in `docs/plan/` are left untouched. To get the new flow block into an existing `AGENTS.md`, run `flow-init` again or copy the block from `flow-init/references/guide-project-instructions.md`.

## Development and packaging

The default source repository is `https://github.com/andrelucassvt/brain-flows`, on the `main` branch. Synchronization reads the skills from `plugins/brain-flows/skills/` and copies only the three Brain Flows skills to `.claude/skills/` and `.agents/skills/`, and the `orq-*` subagents from `plugins/brain-flows/agents/` to `.claude/agents/`, leaving the project's own subagents untouched; `package-brain.sh` also updates `.github/skills/`.

```bash
./sync-brain.sh
```

To use a different source or branch without editing the script:

```bash
SOURCE_REPO=https://github.com/organization/repository.git SOURCE_BRANCH=develop SOURCE_SKILLS_PATH=plugins/brain-flows/skills SOURCE_AGENTS_PATH=plugins/brain-flows/agents ./sync-brain.sh
```

To recreate `plugins/brain-flows/skills/` and `plugins/brain-flows/agents/` from `.claude/`, run:

```bash
./package-brain.sh
```

Before a release, bump the version with `./bump-brain.sh <version>`, run the platform validators, and record the change in `CHANGELOG.md`.

### Local validation

Claude Code:

```bash
claude plugin validate .
claude plugin validate ./plugins/brain-flows
```

Codex:

```bash
codex plugin marketplace add "$PWD"
codex plugin marketplace list
```

## Support and policies

- [Support](SUPPORT.md)
- [Privacy Policy](PRIVACY.md)
- [Terms of Use](TERMS.md)
- [MIT License](LICENSE)
