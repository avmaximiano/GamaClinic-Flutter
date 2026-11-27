# GamaClinic Flutter — App Clínica

Aplicativo Android **offline** para a clínica da Dra. Ana Carla Maximiano, feito em Flutter
com banco local SQLite (`sqflite`). Sem backend, sem internet, sem login: todos os dados ficam
no aparelho.

Projeto acadêmico. Os dados de demonstração são fictícios (LGPD): nomes inventados, nada de
paciente real.

## O que o app faz

- **Início** — contadores de pacientes, agendamentos de hoje e produtos vencidos, atualizados ao
  voltar de outra tela ou do segundo plano. O card "Agendamentos hoje" abre a lista do dia, de onde
  se entra no paciente ou se vai direto ao vínculo de produto.
- **Pacientes** — cadastro, lista, busca por nome (ignora acento e maiúsculas), edição e
  exclusão protegida por histórico.
- **Agendamentos** — por paciente, com data e hora, sem duplicar o mesmo horário do mesmo
  paciente e sem permitir data no passado.
- **Produtos** — nome, lote, validade, preço e **quantidade em estoque**; produto vencido é
  destacado na lista e produto sem saldo aparece como "Sem estoque".
- **Vínculo de aplicação** — registra o uso de um produto por um paciente, com **quantidade**,
  e dá **baixa no estoque** na mesma transação. Produto vencido ou sem estoque **aparece
  desabilitado com o motivo** e o vínculo é recusado com mensagem explícita, tanto na tela
  quanto na camada de dados.

Regra central da demo: **vencer hoje ainda vale; vencido de ontem não pode ser vinculado**, e
o app mostra isso em vez de esconder o produto.

## Estado atual

18 de 18 tarefas do plano concluídas, mais o aditamento de estoque (2026-11-27): saldo por
produto, quantidade no vínculo e baixa atômica no estoque.

| Pronto | Falta |
|---|---|
| Toolchain Docker + APK de fumaça | Verificação no aparelho (S25 FE) |
| Modelos, preço em centavos, validade, validações | |
| SQLite v2 (com migração de v1) + os 4 repositórios | |
| Shell do app, tema, rotas, contadores do Início | |
| Tela de pacientes completa | |
| Detalhe do paciente: histórico de agendamentos e aplicações | |
| Agenda agrupada por dia com novo agendamento | |
| Produtos: lista com saldo e selo de vencido, cadastro, edição e exclusão | |
| Vincular produto: quantidade com baixa no estoque, vencidos e sem estoque visíveis e bloqueados | |
| Seed de demonstração idempotente (5 pacientes, 6 produtos com saldo, 3 agendamentos, 2 aplicações — nomes fictícios, LGPD) | |
| APK de release com seed (`--dart-define=SEED=true`), sem permissão de internet, e roteiro da demo (`docs/demo-roteiro.md`) | |

Plano completo em `docs/superpowers/plans/2026-11-26-app-clinica.md`, desenho em
`docs/superpowers/specs/2026-11-26-clinica-app-design.md` e aditamento de estoque em
`docs/superpowers/specs/2026-11-27-estoque-produtos-design.md`.

## Como rodar

Todo comando de Flutter passa por um wrapper que roda em container com teto de CPU e memória
(`--memory=2.5g --cpus=2`), porque o build não pode competir com os serviços do servidor:

```bash
./tool/flutter.sh pub get
./tool/flutter.sh test          # suíte completa (domínio, repositórios e widgets)
./tool/flutter.sh analyze
./tool/flutter.sh build apk --debug
```

O wrapper usa a imagem `instrumentisto/flutter` fixada por digest, com volumes para pub cache,
gradle e Android SDK. Para rodar fora do container, basta `flutter test` / `flutter build apk`
com um Flutter 3.4x instalado — não há passo específico de Docker no código do app.

Os testes de banco usam `sqflite_common_ffi`, então a suíte roda em Linux headless, sem
emulador.

## Estrutura

```
lib/
  main.dart              # abre o banco e injeta repositórios via Provider
  app.dart               # MaterialApp, tema Material 3, rotas nomeadas
  domain/
    modelos.dart         # Paciente, Produto, Agendamento, Aplicacao (toMap/fromMap)
    regras.dart          # preço, validade e validações — funções puras
    erros.dart           # DependenciaExistenteError, ConflitoHorarioError, ProdutoVencidoError
  data/
    db.dart              # schema v1, PRAGMA foreign_keys = ON
    pacientes_repo.dart  produtos_repo.dart
    agendamentos_repo.dart  aplicacoes_repo.dart
  ui/
    inicio/  pacientes/  produtos/  agendamentos/  vincular/  widgets/
test/                    # mesmos eixos: domain/, data/, ui/
tool/flutter.sh          # wrapper do toolchain em Docker
```

Camadas explícitas e sem geração de código: regras de negócio em funções puras, reexecutadas
pelos repositórios (**dupla barreira** — bloquear só na tela não é o suficiente), estado com
`ChangeNotifier`.

## Modelo de dados (SQLite v1)

`pacientes`, `produtos`, `agendamentos` e `aplicacoes`. Dinheiro em **centavos (`INTEGER`)**,
nunca ponto flutuante; datas em ISO-8601 (`YYYY-MM-DD`, e `YYYY-MM-DDTHH:MM` em agendamentos).

`ON DELETE RESTRICT` nas chaves estrangeiras é a proteção de histórico: paciente ou produto com
registro vinculado não pode ser excluído, e o app explica o motivo em vez de estourar um erro
de banco.

## Requisitos

- Android (`minSdk 21`), testado como alvo no Samsung Galaxy S25 FE.
- Sem permissão de `INTERNET` no manifesto.
- Flutter stable (Dart 3), `sqflite`, `path`, `provider`, `intl ^0.20.2`.
