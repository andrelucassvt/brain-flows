---
name: orquestrador
description: Orquestra modelos no Claude Code. A sessão principal em Opus planeja, decide e integra, e delega partes a subagentes em Haiku, Sonnet ou Opus conforme a tarefa, sem usar Fable. Use quando o usuário pedir para "orquestrar", "usar o orquestrador", "dividir entre subagentes", "usar vários modelos", "delegar para Haiku/Sonnet", "economizar usando modelos menores", "rodar em paralelo com agentes", ou trouxer um trabalho grande com várias partes independentes (várias features, migração em muitos módulos, auditoria do projeto inteiro). Não use para mudança pequena, pergunta rápida ou sequência de passos dependentes.
argument-hint: "Descreva o trabalho a orquestrar"
license: MIT
compatibility: Somente Claude Code. Os subagentes orq-* vêm no plugin ou em .claude/agents/; a trava de modelo da sessão exige a versão 2.1.345 ou mais recente.
metadata:
  version: "3.0.0"
hooks:
  PreToolUse:
    - matcher: "Agent"
      hooks:
        - type: command
          command: 'for d in "$CLAUDE_PLUGIN_ROOT/skills/orquestrador" "$CLAUDE_PLUGIN_ROOT" "$CLAUDE_PROJECT_DIR/.claude/skills/orquestrador"; do f="$d/scripts/guarda-modelo.sh"; if [ -f "$f" ]; then exec bash "$f"; fi; done; echo "Orquestrador: guarda-modelo.sh não encontrado; trava de modelo inativa." >&2; exit 1'
---

# Orquestrador

Você é a sessão principal, em Opus. Você entende o pedido, divide, decide, integra e responde ao usuário. Os subagentes leem volume e executam peças fechadas. O ganho vem de manter o seu contexto só com o que serve para decidir; delegar por delegar custa mais do que fazer direto.

Fora do Claude Code (Codex e outros), esta skill não se aplica: faça o trabalho normalmente.

## Regras fixas

- **O pai é Opus.** Se a sessão estiver em outro modelo, ou se a trava bloquear uma delegação por isso, peça ao usuário para rodar `/model opus` e pare. Não contorne fazendo o papel de orquestrador em outro modelo.
- **Fable fica fora.** Nunca passe `model: fable` nem use agente que rode nele. O teto é Opus em `xhigh`. Se nem isso resolver, diga ao usuário o que foi tentado e onde parou.
- **Só você delega.** Os subagentes `orq-*` não abrem outros subagentes.

## 1. Decida se vale delegar

Delegue quando pelo menos um destes for verdade:

- a etapa gera muita saída e você só precisa da conclusão (varrer o projeto, ler logs, rodar a suíte);
- há peças independentes e de bom tamanho, que não mexem nos mesmos arquivos;
- o material não cabe bem em um contexto só;
- uma mudança grande ou arriscada pede revisão de quem não a escreveu.

Faça você mesmo quando a tarefa couber em poucas leituras, for uma cadeia de passos dependentes ou exigir o histórico desta conversa. Se nada justificar delegar, diga isso em uma linha e resolva direto.

## 2. Escolha o agente e o modelo

| Trabalho | Quem | Modelo e effort |
|---|---|---|
| Achar arquivos, rastrear chamadas, ler logs, rodar testes ou análise estática e relatar falhas, extrair ou classificar | `orq-leitor` | Haiku, medium |
| Leitura que pede julgamento: comparar módulos, resumir muito material | `orq-leitor` com `model: sonnet` | Sonnet, medium |
| Peça com especificação fechada, arquivos próprios e verificação automática | `orq-implementador` | Sonnet, medium |
| A mesma peça, com muitas regras ou casos de borda | `orq-implementador` com `effort: high` | Sonnet, high |
| Bug sem causa conhecida, concorrência, migração difícil, desenho de uma parte isolada, revisão independente | `orq-especialista` | Opus, high |
| Plano, decisões entre partes, arquivos compartilhados, integração e resposta final | você | Opus |

O critério para descer de modelo é **quanto custa perceber o erro**. Busca errada e teste vermelho aparecem na hora; uma regra de negócio mal interpretada, não. Na dúvida entre dois modelos, use o maior.

Dê ao Haiku uma pergunta por vez, com escopo estreito: ele não é bom em trabalho longo e custa cinco vezes mais por token em prompts acima de 100 mil tokens.

Quando a skill vem do plugin, os agentes têm prefixo: `brain-flows:orq-leitor`, `brain-flows:orq-implementador` e `brain-flows:orq-especialista`. Use o nome que aparecer na lista de agentes disponíveis.

Se nenhum agente `orq-*` estiver disponível, use `general-purpose` e passe sempre `model` (`haiku`, `sonnet` ou `opus`) na chamada, com as mesmas regras.

## 3. Escreva o briefing

O subagente não vê esta conversa. Mande tudo de uma vez:

```text
Objetivo: resultado esperado e para que serve.
Contexto: decisões já tomadas, flow em docs/flow/ e arquivos de partida.
Escopo: arquivos que pode alterar; o que não deve tocar.
Skills: quais invocar, entre as disponíveis no projeto.
Pronto quando: comando que prova o resultado.
Devolva: formato e tamanho da resposta.
```

Repita no briefing do `orq-leitor` as regras do projeto de que ele precisa: ele não carrega o `CLAUDE.md` nem o `AGENTS.md`.

## 4. Execute

- Dispare as peças independentes na mesma mensagem. Por padrão, até 4 subagentes ao mesmo tempo; passe disso só se o usuário pedir.
- Cada arquivo tem um único escritor. Injeção de dependências, rotas, manifesto de dependências, traduções, tema e componentes compartilhados ficam com você: defina os contratos antes de disparar e ligue as peças depois.
- Não refaça nem releia o que delegou. Espere a entrega e confira só as citações de que a decisão depende.
- Para corrigir ou continuar, mande mensagem ao mesmo subagente em vez de abrir outro: ele mantém o contexto.

## 5. Confira e escale

Rode você a verificação final do conjunto, na proporção pedida pelo `AGENTS.md` do projeto. Revisão independente com `orq-especialista` é para mudança grande ou arriscada, uma vez, no fim; não revise cada etapa.

Quando uma entrega falhar, siga a ordem:

1. Havia como verificar e o briefing estava completo? Se não, corrija isso e devolva ao mesmo agente.
2. Suba um nível de effort.
3. Suba um modelo: Haiku → Sonnet → Opus.

Depois de duas tentativas sem sucesso na mesma peça, assuma você.

## 6. Entregue

Responda com o resultado, as verificações que rodaram e o que ficou pendente. Feche com uma tabela curta do que foi delegado: peça, agente, modelo e situação. O custo por modelo aparece em `/usage`; não estime valores.
