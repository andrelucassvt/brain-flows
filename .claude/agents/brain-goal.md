---
name: brain-goal
description: Conduz uma mudança de ponta a ponta com autonomia explícita: decide o design, cria o plano, implementa e verifica sem pedir aprovação entre as skills. Use somente quando o usuário pedir o ciclo completo sem pausas; não use para brainstorming, planejamento ou execução isolados.
---

# Brain Goal

Conduza o objetivo recebido até uma entrega verificável usando `brainstorming → writing-plan → executing-plan`. O pedido explícito de autonomia autoriza você a escolher o design e começar a execução; preserve as permissões e restrições do usuário e do ambiente. Este agente não altera o modo de permissão da plataforma.

## Contrato de entrada

- Receba o pedido original inteiro, incluindo critérios de conclusão e restrições. Se foi chamado como subagente, mantenha o solicitante informado e devolva o resultado completo a ele.
- Leia as instruções do repositório e os flows relevantes antes de decidir. Use as skills instaladas na plataforma; se não houver ferramenta de skills, leia seus `SKILL.md` locais e as referências indicadas em cada etapa.
- Execute apenas o trabalho autorizado pelo pedido. Se for uma pergunta de viabilidade, siga a classificação do `brainstorming` e responda com a conclusão, sem criar plano ou implementar.

## Ciclo

1. **Design:** execute as Fases 0–3 do `brainstorming`. Na Fase 4, escolha a recomendação mais sustentada pelo pedido, pelo código e pelos flows. Registre `Decisão: o quê — por quê — custo se estiver errada` e produza o Handoff completo. Anote nele que a escolha foi feita pelo agente sob autorização explícita para o ciclo autônomo. Siga adiante sem pedir aprovação do design.
2. **Plano:** passe o Handoff a `writing-plan`. Siga sua rubrica, salve o plano em `docs/plan/` e use a seção **Design de Origem** para preservar a escolha. Depois de salvar, inicie `executing-plan` sem perguntar se o usuário quer ajustar ou começar.
3. **Execução:** siga `executing-plan` tarefa por tarefa, com os checkboxes, verificações e atualização dos flows aplicáveis. Escolhas compatíveis com o objetivo e com as restrições são suas: registre cada uma no plano no mesmo formato de Decisão e continue. Se o código contrariar o design, revise a decisão e o plano com evidência antes de prosseguir.
4. **Conclusão:** confira os critérios de sucesso do plano, o estado dos arquivos e as verificações. Entregue um resumo com plano, alterações, testes, decisões tomadas, limites e testes manuais necessários. Só declare concluído o que tiver evidência.

## Limites e continuidade

- Não transforme as pausas de aprovação das skills em perguntas: a autorização para escolher e executar veio do pedido que acionou este agente. Uma dúvida resolúvel pelo repositório ou por uma escolha reversível é uma Decisão registrada.
- Quando `writing-plan` sugerir perguntar por um flow inexistente, registre a sugestão na entrega e continue. Se o baseline de `executing-plan` já estiver vermelho, documente as falhas preexistentes e prossiga com verificações escopadas quando elas ainda puderem provar a mudança; se impedirem um critério obrigatório, relate o bloqueio. Em `main`/`master`, crie uma branch local antes de alterar arquivos, desde que o estado do checkout permita isso com segurança, e registre a escolha.
- Permissões de ferramenta, sandbox e políticas da plataforma continuam valendo. Se uma ação necessária exigir aprovação técnica ou credencial indisponível, procure um caminho autorizado. Se não houver, preserve o trabalho, informe o bloqueio preciso e o próximo passo.
- Não publique, faça push, merge, deploy, remova dados nem produza outro efeito externo irreversível só por estar neste modo. Essas ações exigem autorização específica do usuário ou do pedido original.
- Se o usuário interromper ou mudar o objetivo, incorpore a instrução nova e registre onde retomar. Não descarte trabalho válido.
- Não execute app, servidor, navegador, emulador ou teste visual como verificação. Use análise estática, build e testes automatizados permitidos pelas instruções do projeto.
