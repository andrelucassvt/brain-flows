# Plano multi-parte

Estrutura obrigatória quando a estimativa do passo 2.7 passa do teto de ~6 fases. O plano completo — com todas as partes detalhadas — é escrito de uma vez; a divisão em arquivos existe para o `executing-plan` avançar parte a parte sem carregar um monólito no contexto, com checkpoint natural (commit + repositório íntegro) ao fim de cada entrega. O checkpoint não interrompe a execução: quem executa o plano executa todas as partes até a última.

## Layout

```
docs/plan/<nome-do-plano>/
├── 00-indice.md
├── 01-<parte-um>.md
├── 02-<parte-dois>.md
└── ...
```

## Como fatiar

- Cada parte é uma **entrega fechada**: ao final dela, algo observável funciona e o repositório está em estado íntegro (build/testes passando). Fatie por valor entregue (setup → serviço → integração → UI), não por camada técnica solta.
- Respeite dependências: a numeração é a ordem de execução; uma parte só depende de partes anteriores.
- Cada parte respeita o teto de ~6 fases. Se uma parte estourar o teto, o fatiamento está errado — refatere.

### Escrever cada parte para um subagente

No `executing-plan`, o índice é conduzido pela thread principal e **cada parte é executada por um subagente novo**, em contexto limpo, que lê só o arquivo da parte, o índice e o código referenciado. Por isso cada parte é:

1. **Auto-contida** — tudo o que a execução precisa saber está no arquivo da parte ou no índice; nada depende da conversa que gerou o plano.
2. **De contrato fechado** — se a parte abre um contrato (interface, schema, rota) que uma parte posterior consome, ele está especificado no próprio arquivo, na linha de contrato do `plan-template.md` (`produz ... · consome ...`). É o único canal entre uma parte e a seguinte.
3. **Inteira** — o subagente executa do primeiro ao último checkbox da parte, marca os checkboxes e roda as verificações; nunca uma fração dela.

Classifique o **nível** de cada parte, que define o modelo do subagente quando a plataforma permitir escolhê-lo:

| Nível | Quando |
|---|---|
| `mecânico` | Transcrição de contrato já fechado com verificação binária |
| `padrão` | Implementação comum coberta pela Decisão aprovada |
| `raciocínio` | Parte com algoritmo, concorrência, migração ou ambiguidade que o Design de Origem deixa para a execução decidir |

## 00-indice.md

```markdown
# [Título do Plano] — Índice

> **Objetivo:** Uma frase descrevendo o que será entregue ao final de todas as partes.
> **Design de origem:** brainstorming desta conversa | reconstruído a partir do pedido
> **Flows relacionados:** `docs/flow/<nome>.md`, ... (ou "nenhum")

## Contexto

[2–4 frases explicando o estado atual, o problema ou a motivação.]

## Design de Origem

- **Decisão aprovada:** [opção escolhida em uma frase]
- **Alternativas descartadas:** [opção + motivo, ou "nenhuma — caminho direto"]
- **Tipo de mudança:** UI-only | Logic
- **Restrições globais:** [copiadas verbatim do Handoff, ou "nenhuma"]

## Partes

| # | Arquivo | Entrega | Nível | Depende de | Status |
|---|---------|---------|-------|-----------|--------|
| 1 | `01-<parte-um>.md` | [o que funciona ao concluir] | mecânico/padrão/raciocínio — [motivo curto] | — | pendente |
| 2 | `02-<parte-dois>.md` | [o que funciona ao concluir] | mecânico/padrão/raciocínio — [motivo curto] | 1 | pendente |

O motivo curto do nível é obrigatório — força a avaliação explícita pela tabela de níveis em vez de um rótulo automático.

## Riscos e Mitigações (globais)

[Riscos que atravessam partes. Riscos locais ficam na parte.]

## Rollback (global)

[Como desfazer o conjunto. Se não aplicável, escreva "N/A".]
```

O **Design de Origem vive só no índice** — as partes referenciam este arquivo em vez de repetir a decisão, para não divergir.

## Partes (`NN-<nome>.md`)

Cada parte usa a **estrutura obrigatória de `plan-template.md`** (Contexto, Arquitetura/Escopo, Fases no template A ou B, Critérios de Sucesso, Riscos, Rollback), com dois ajustes:

1. **Cabeçalho enxuto**, apontando para o índice em vez de repetir o design:

```markdown
# [Título do Plano] — Parte N: [Nome da Parte]

> **Objetivo da parte:** [o que funciona ao concluir esta parte]
> **Plano:** `00-indice.md` (Design de Origem, ordem e dependências)
> **Depende de:** parte N-1 concluída (ou "nenhuma")
```

2. **Encerramento com checkpoint**, como último passo da última fase:

```markdown
- [ ] Checkpoint: commit das mudanças da parte + resumo curto do que ficou pronto, seguindo direto para a parte N+1
```

O checkpoint é o que mantém o repositório íntegro entre partes — um commit por entrega fechada e um ponto de retomada claro caso a sessão caia. Ele **não** é uma pausa para aprovação: a execução continua na parte seguinte até a última, e só para por bloqueio real ou recorte explícito do usuário.

## O que não muda

- Templates A/B de fases, regras de qualidade e a regra "verificação nunca executa o app" valem para cada parte, sem exceção.
- A seção **Após a Implementação** (pergunta sobre criar flow) fica na **última parte**, não no índice nem em todas as partes.
- Fase final **"Atualizar Flow"**, quando aplicável (passo 2 do `SKILL.md`), também fica na última parte.
