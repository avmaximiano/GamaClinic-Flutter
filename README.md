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

## Pré-requisitos

O projeto usa Flutter stable com Dart **3.11.4 ou superior** (declarado em `pubspec.yaml`:
`environment: sdk: ^3.11.4`). Há dois caminhos para compilar — escolha **um**:

**Caminho A — Docker (recomendado, é o que o projeto usa)**
- Docker instalado e funcionando (`docker run hello-world` deve rodar)
- Seu usuário no grupo `docker` (no Linux): `sudo usermod -aG docker $USER` e abrir sessão nova

**Caminho B — Flutter instalado na máquina**
- Flutter stable com Dart 3.11.4+ ([docs.flutter.dev/get-started/install](https://docs.flutter.dev/get-started/install))
- Android SDK + JDK 17 (o Android Studio instala os dois)
- Emulador Android criado, ou aparelho físico com depuração USB ativada

Confirme o ambiente antes de seguir:

```bash
flutter doctor                 # Caminho B
flutter doctor --android-licenses   # aceite as licenças do Android SDK
```

## Como rodar — Caminho A (Docker)

Todo comando de Flutter passa por um wrapper que roda em container com teto de CPU e memória
(`--memory=2.5g --cpus=2`), porque o build não pode competir com os serviços do servidor:

```bash
./tool/flutter.sh pub get
./tool/flutter.sh test          # suíte completa (domínio, repositórios e widgets)
./tool/flutter.sh analyze
./tool/flutter.sh build apk --debug
```

O wrapper usa a imagem `instrumentisto/flutter` fixada por digest, com volumes para pub cache,
gradle e Android SDK. **A primeira execução baixa a imagem e o Android SDK (alguns GB)** — pode
levar 10 a 20 minutos dependendo da conexão. As seguintes são rápidas.

Para rodar no aparelho a partir do container, o aparelho precisa estar acessível ao Docker; na
prática, o caminho mais simples é gerar o APK e instalá-lo (ver abaixo).

## Como rodar — Caminho B (Flutter instalado)

```bash
flutter --version        # confirme Dart 3.11.4+
flutter pub get
flutter test             # suíte completa
flutter analyze
flutter run              # com emulador aberto ou celular conectado
```

Os testes de banco usam `sqflite_common_ffi`, então a suíte roda em Linux headless, sem
emulador — não é necessário aparelho para validar a lógica.

## Rodar no aparelho físico

1. No celular: **Configurações → Sobre o telefone → toque 7× em "Número da versão"** para liberar
   as opções de desenvolvedor.
2. Ative **Depuração USB**.
3. Conecte o cabo e autorize a chave RSA que aparece na tela.
4. Confirme que o aparelho é visto: `flutter devices`.
5. Rode: `flutter run` (ou `./tool/flutter.sh run`, no caminho A).

## Gerar o APK de demonstração (com seed)

O APK de release usado na apresentação é gerado com dados fictícios de demonstração:

```bash
flutter build apk --release --dart-define=SEED=true
```

Saída: `build/app/outputs/flutter-apk/app-release.apk`

No caminho A, o mesmo comando com o wrapper:

```bash
./tool/flutter.sh build apk --release --dart-define=SEED=true
```

Sem `--dart-define=SEED=true` o app sobe vazio — o seed só roda quando essa flag é passada.

## Instalar o APK no celular

1. Copie o `app-release.apk` para o aparelho (cabo, Drive ou WhatsApp).
2. Toque no arquivo e permita **"instalar de fontes desconhecidas"** para o app usado na
   transferência.
3. Conclua a instalação e abra o app.

O aplicativo **não pede permissão de internet** — o `AndroidManifest.xml` não declara `INTERNET`,
o que é proposital: tudo funciona offline.

## Problemas comuns

| Sintoma | Causa provável | Solução |
|---|---|---|
| `permission denied` ao rodar o wrapper | usuário fora do grupo `docker` | `sudo usermod -aG docker $USER` e reabrir a sessão |
| `cmdline-tools component is missing` no `flutter doctor` | Android SDK incompleto | instale "Android SDK Command-line Tools" pelo Android Studio (SDK Manager) |
| Erro de licença ao compilar | licenças não aceitas | `flutter doctor --android-licenses` |
| Gradle falha com versão de Java | JDK diferente de 17 | aponte o JDK 17 do Android Studio (`flutter config --jdk-dir`) |
| Build para por falta de espaço | imagem + SDK + Gradle passam de 10 GB | libere disco; os volumes Docker do projeto podem ser limpos |
| `No devices found` | aparelho sem depuração USB | ative a depuração e autorize a chave RSA no celular |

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
    db.dart              # schema v2 com migração de v1, PRAGMA foreign_keys = ON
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

## Modelo de dados (SQLite v2)

`pacientes`, `produtos`, `agendamentos` e `aplicacoes`, com migração automática de v1 para v2 na
abertura do banco. Dinheiro em **centavos (`INTEGER`)**, nunca ponto flutuante; datas em ISO-8601
(`YYYY-MM-DD`, e `YYYY-MM-DDTHH:MM` em agendamentos).

`ON DELETE RESTRICT` nas chaves estrangeiras é a proteção de histórico: paciente ou produto com
registro vinculado não pode ser excluído, e o app explica o motivo em vez de estourar um erro
de banco.

## Requisitos

- Android (`minSdk 21`), testado como alvo no Samsung Galaxy S25 FE.
- Sem permissão de `INTERNET` no manifesto.
- Flutter stable com Dart 3.11.4+, `sqflite`, `path`, `provider`, `intl ^0.20.2`.
