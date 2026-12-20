# Perfil de stack: Flutter

Aplique quando o `pubspec.yaml` tiver `flutter:` com `sdk: flutter` em `dependencies`. Este perfil acrescenta itens aos passos do `flow-init`; o resto do fluxo não muda.

Em Flutter, a definição de pronto exige teste em todas as camadas e **golden de toda tela**. O golden é o que permite verificar tela, responsividade, fonte ampliada e modo escuro sem rodar o app: o agente gera o PNG em `flutter test` e o abre para conferir.

## Passo 1 — o que coletar a mais

- **Toolchain:** `.fvmrc` ou `.fvm/` → os comandos do projeto são `fvm flutter`/`fvm dart`. Restrições de `environment` no `pubspec.yaml`.
- **Arquitetura:** gerenciamento de estado (Cubit/Bloc, Riverpod, Provider, `ChangeNotifier`…), DI (GetIt, injectable…), rotas (GoRouter, rotas nomeadas…), l10n (`l10n.yaml`, ARB) e codegen (`build_runner`, `freezed`, `json_serializable`) com o comando de geração.
- **Análise estática:** `analysis_options.yaml` e o pacote de lints incluído.
- **Testes:** layout de `test/`; `dev_dependencies` de teste (`bloc_test`, `mocktail`, `mockito`, `alchemist`, `golden_toolkit`, `integration_test`); `test/flutter_test_config.dart`; helpers (`pumpApp`, helper de golden); `dart_test.yaml` e tags; pastas `goldens/` com PNGs versionados; `integration_test/`; `scripts/check.sh`; workflows de CI e o sistema operacional em que os goldens rodam.
- **Infraestrutura de golden:** existe e está completa quando há (1) carregamento de fontes reais no `flutter_test_config.dart` — sem ele o texto vira blocos e o PNG não serve para conferência —, (2) um helper que gera cada tela numa matriz de tamanhos/escala de fonte/tema e (3) goldens rodando num único sistema operacional no CI. Registre o que falta.

## Camadas de teste

Classifique o código de cada feature nestas camadas, usando o vocabulário real do projeto (se não há camada de domínio, a coluna é `n/a`):

| Camada | Código típico | Evidência de teste |
|--------|---------------|--------------------|
| Model | `*_model.dart`, DTOs com `fromJson`/`toJson` | unidade: ida e volta JSON, campo ausente/nulo |
| DataSource | `*_datasource.dart`, clientes HTTP/storage | unidade com cliente fake (`MockClient`, fake de storage) |
| Repository | `*_repository_impl.dart` | unidade com DataSource fake: sucesso, erro HTTP, exceção do cliente, corpo inválido, offline |
| Domínio | entities com regra, use cases | unidade cobrindo cada ramo |
| Estado | Cubit, Bloc, ViewModel, Notifier, Controller | sequência de estados (`blocTest` ou equivalente) com repositório fake |
| View | `*_view.dart`, `*_page.dart`, `*_screen.dart` | widget test dos estados e interações |
| Golden | cada tela | `matchesGoldenFile` por estado da tela, com PNG versionado |

Teste de fluxo (critério de aceite que atravessa telas, em `flutter test`) não é coluna: liste os existentes na tabela de tipos de teste.

## Passo 2 — no mapa

- Na tabela **Testes**, uma linha para golden com o estado da infraestrutura (fontes, helper de matriz, tag, CI) e outra para fluxo, se existir.
- Em **Cobertura por camada**, use as colunas: `Model/DataSource`, `Repository`, `Domínio`, `Estado`, `View`, `Golden`.
- `✅` em Golden só quando **todas** as telas da feature têm golden; caso contrário, `❌` com as telas faltantes em **Lacunas**.
- Infraestrutura de golden ausente ou incompleta vai em **Observações**, dizendo qual das três partes falta.

## Passo 5 — bloco para o `AGENTS.md`

Anexe conforme a seção 4.2 do guia, trocando apenas `flutter`/`dart` pelo comando real do projeto (ex.: `fvm flutter`) e os nomes de camada pelo vocabulário do projeto:

```markdown
## 🧪 Testes por camada e golden (definição de pronto)

Uma mudança só está pronta com teste em cada camada que ela tocou. Invoque a skill `flutter-testing` ao escrever ou revisar testes, se ela existir no projeto; as regras abaixo valem sempre.

| Tocou em | Teste obrigatório |
|---|---|
| Model / DTO | ida e volta JSON e campo ausente ou nulo |
| DataSource | sucesso e erro com cliente fake |
| Repository | sucesso, erro HTTP, exceção do cliente, corpo inválido e offline, com DataSource fake |
| Regra de domínio / use case | cada ramo da regra |
| Cubit / ViewModel | sequência de estados — sucesso, erro, vazio, carregando — com repositório fake |
| Tela | widget test dos estados e interações **e** golden de cada estado |

**Golden é obrigatório para toda tela nova ou alterada** — é como a tela é verificada sem rodar o app.

- Cada estado da tela (carregando, conteúdo, vazio, erro) gera goldens na matriz do helper do projeto: celular pequeno, celular, tablet, fonte 2x e modo escuro.
- **Golden novo:** gere só o arquivo da tela com `flutter test --update-goldens <arquivo_de_teste>`, **abra cada PNG gerado** e confira overflow (faixa amarela e preta), texto cortado, contraste no modo escuro e uso do espaço no tablet. Só então considere a tela pronta.
- **Golden existente que falhou:** abra os PNGs em `failures/` (`*_testImage.png`, `*_isolatedDiff.png`). Diferença que a tarefa não pediu é regressão: corrija o código. Diferença pedida pela tarefa: regrave só os goldens das telas da tarefa e liste-os na entrega para revisão humana.
- Nunca rode `--update-goldens` na suíte inteira nem em telas fora do escopo da tarefa para ficar verde.
- Overflow no golden falha o teste: corrija o layout, não o teste.
- Sem infraestrutura de golden (fontes reais no `test/flutter_test_config.dart` e helper de matriz), monte-a antes do primeiro golden.

**Antes de dizer pronto:** `dart format --set-exit-if-changed lib test`, `flutter analyze` e `flutter test` (goldens incluídos) passando. Na entrega, liste cada golden criado ou regravado.
```

## Ao finalizar

Acrescente ao relatório as telas sem golden, as camadas `❌` mais arriscadas e as partes da infraestrutura de golden que faltam. Corrigir é outra tarefa: ofereça, sem executar — `flow-init` não modifica código.
