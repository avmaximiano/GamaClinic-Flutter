# App Clínica — Plano de Implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Entregar um app Flutter Android offline, com cadastro de pacientes, agendamentos, produtos (nome, lote, validade, preço) e vínculo de aplicação de produto ao paciente, recusando produto vencido.

**Architecture:** App Flutter de camada única com SQLite local (`sqflite`). Regras de negócio em funções puras (`lib/domain/regras.dart`), testáveis sem banco; persistência em quatro repositórios que recebem `Database`; UI em telas por feature com `Provider`/`ChangeNotifier`.

**Tech Stack:** Flutter stable, Dart 3, `sqflite`, `path`, `provider`, `intl`; dev: `sqflite_common_ffi`, `flutter_test`. Android `minSdk 21`. Sem backend, sem rede.

**Spec:** `docs/superpowers/specs/2026-11-26-clinica-app-design.md`

## Global Constraints

- Android apenas; `minSdk = 21`; alvo de build: Samsung Galaxy S25 FE.
- Sem `INTERNET` no `AndroidManifest.xml`; sem backend e sem sincronização.
- Datas em ISO-8601: `YYYY-MM-DD` para datas, `YYYY-MM-DDTHH:MM` para agendamentos.
- Dinheiro em `INTEGER` de centavos. Nunca `double`.
- Interface em pt-BR, Material 3, locale `pt_BR` no `intl`.
- Regras de negócio vivem em `lib/domain/regras.dart` como funções puras e são reexecutadas nos repositórios (dupla barreira).
- Um produto vence quando `validade < hoje` (comparação por data local); vencer hoje é permitido.
- Nenhum dado real de paciente: seed é fictício.
- Toda tarefa termina com `flutter test` verde e commit próprio.

## Review Focus

1. **Produto que vence hoje** — o usuário espera conseguir vincular; um erro de comparação com hora/fuso transformaria hoje em vencido. Teste em Task 4 (`validade == hoje` → permitido) e em Task 10 (repositório aceita).
2. **Preço digitado de formas diferentes** — `12,50`, `1.234,56`, `0,99`, e lixo como `12.5`/`abc`. Esperado: virar centavos corretos ou recusar com mensagem, nunca gravar valor errado. Testes em Task 3.
3. **Excluir paciente/produto que já tem histórico** — o usuário espera uma recusa explicada, não um erro de banco na cara. Testes em Task 7/8/10 (`DependenciaExistenteError`).
4. **Texto em branco ou só espaços** em nome, lote e busca — esperado: recusar no cadastro e devolver lista vazia na busca, sem exceção. Testes em Task 5 (validação) e Task 7 (busca).
5. **Data de aplicação no futuro ou depois da validade do produto** — esperado: recusa com mensagem específica. Testes em Task 4 e Task 16.

---

### Task 1: Toolchain em Docker e APK de fumaça

**Files:**
- Create: `tool/flutter.sh` (wrapper que roda Flutter em container com limites de recurso)
- Create: `pubspec.yaml` (via `flutter create`)
- Modify: `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Produces: `tool/flutter.sh <args...>` executável, que roda `flutter <args...>` no container com o projeto montado em `/app`; projeto Flutter compilável em `/home/alex/repos/clinica-app`.

**Global:** nenhum comando de Flutter roda direto no host. Tudo passa pelo wrapper, com `--memory=2.5g --cpus=2`, para não derrubar Hermes, Evolution, Postgres ou Caddy.

- [ ] **Step 1: Baixar e fixar a imagem**

Run:
```bash
docker pull instrumentisto/flutter:3.41.6-androidsdk36
docker inspect instrumentisto/flutter:3.41.6-androidsdk36 --format '{{index .RepoDigests 0}}'
```
Expected: pull completa (~3,2 GB) e o digest `instrumentisto/flutter@sha256:...` é impresso; guardar esse digest para o Step 2.

- [ ] **Step 2: Criar o wrapper `tool/flutter.sh`**

```bash
#!/usr/bin/env bash
set -euo pipefail
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
IMAGE="instrumentisto/flutter@sha256:<DIGEST_DO_STEP_1>"
exec nice -n 10 docker run --rm \
  --memory=2.5g --cpus=2 \
  --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -e GRADLE_USER_HOME=/tmp/.gradle -e PUB_CACHE=/tmp/.pub-cache \
  -v "$PROJ":/app -w /app \
  -v clinica_gradle:/tmp/.gradle -v clinica_pub:/tmp/.pub-cache \
  "$IMAGE" flutter "$@"
```
Depois: `chmod +x tool/flutter.sh`.

- [ ] **Step 3: Verificar o toolchain**

Run: `tool/flutter.sh --version`
Expected: `Flutter 3.41.6` e `Dart` compatível, sem erro de licença Android.

- [ ] **Step 4: Criar o projeto**

Run: `tool/flutter.sh create --org br.com.gamaclinica --project-name clinica_app --platforms android .`
Expected: `lib/main.dart`, `android/`, `test/` criados; `docs/` e `tool/` preservados.

- [ ] **Step 5: Fixar minSdk e nome do app**

Em `android/app/build.gradle.kts`, em `defaultConfig`: `minSdk = 21` (se o template/imagem exigir mínimo maior, usar o mínimo que o build aceita e registrar o motivo no ledger).
Em `android/app/src/main/AndroidManifest.xml`: `android:label="Clínica Ana Carla"`.
Em `android/gradle.properties`, acrescentar `org.gradle.jvmargs=-Xmx1g -XX:MaxMetaspaceSize=512m`.

- [ ] **Step 6: Provar que compila**

Run: `tool/flutter.sh build apk --debug`
Expected: `✓ Built build/app/outputs/flutter-apk/app-debug.apk`; durante o build, `docker stats --no-stream` mostra no máximo ~2,5 GB de uso.

- [ ] **Step 7: Confirmar que os serviços seguem de pé**

Run: `docker ps --format '{{.Names}}\t{{.Status}}' && curl -s -o /dev/null -w '%{http_code}\n' https://evo.gama.net.br/manager/`
Expected: containers Up e HTTP 200 — o build não afetou a produção.

- [ ] **Step 8: Commit**

```bash
git add -A
git commit -m "chore: toolchain Flutter em Docker com limites e APK de fumaça"
```

### Task 2: Modelos

**Files:**
- Create: `lib/domain/modelos.dart`
- Test: `test/domain/modelos_test.dart`

**Interfaces:**
- Produces: `class Paciente`, `class Produto`, `class Agendamento`, `class Aplicacao`, cada uma com `final int? id`, campos da spec, `Map<String, Object?> toMap()` e `factory X.fromMap(Map<String, Object?> map)`. Mapeamento de colunas idêntico ao schema da Task 6.

- [ ] **Step 1: Escrever o teste de ida e volta**

```dart
test('Produto faz round-trip por toMap/fromMap', () {
  final p = Produto(nome: 'Ácido Hialurônico', lote: 'L-001',
      validade: '2027-03-31', precoCentavos: 1250, criadoEm: '2026-11-26T10:00:00');
  final volta = Produto.fromMap({...p.toMap(), 'id': 7});
  expect(volta.id, 7);
  expect(volta.precoCentavos, 1250);
  expect(volta.validade, '2027-03-31');
});
```

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/domain/modelos_test.dart`
Expected: FAIL — `Produto` não definido.

- [ ] **Step 3: Criar as quatro classes**

Campos exatamente como no schema: `Paciente(nome, telefone?, nascimento?, observacoes?, criadoEm)`, `Produto(nome, lote, validade, precoCentavos, criadoEm)`, `Agendamento(pacienteId, dataHora, observacoes?, criadoEm)`, `Aplicacao(pacienteId, produtoId, data, observacoes?, criadoEm)`. `toMap()` omite `id` quando nulo; `fromMap` lê `id` como `int?`.

- [ ] **Step 4: Rodar e ver passar**

Run: `flutter test test/domain/modelos_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/domain/modelos.dart test/domain/modelos_test.dart
git commit -m "feat: modelos de paciente, produto, agendamento e aplicação"
```

---

### Task 3: Preço em centavos

**Files:**
- Create: `lib/domain/regras.dart`
- Test: `test/domain/preco_test.dart`

**Interfaces:**
- Produces: `int? parsePrecoCentavos(String texto)` e `String formatarPreco(int centavos)`.

- [ ] **Step 1: Escrever os testes**

```dart
expect(parsePrecoCentavos('12,50'), 1250);
expect(parsePrecoCentavos('1.234,56'), 123456);
expect(parsePrecoCentavos('0,99'), 99);
expect(parsePrecoCentavos('12,5'), 1250);   // uma casa decimal
expect(parsePrecoCentavos('12'), 1200);     // sem decimal
expect(parsePrecoCentavos('12.5'), null);   // ponto não é separador decimal
expect(parsePrecoCentavos('abc'), null);
expect(parsePrecoCentavos(''), null);
expect(parsePrecoCentavos('-3,00'), null);
expect(formatarPreco(1250), 'R\$ 12,50');
expect(formatarPreco(123456), 'R\$ 1.234,56');
```

- [ ] **Step 2: Rodar e ver falhar**

Run: `flutter test test/domain/preco_test.dart`
Expected: FAIL — `parsePrecoCentavos` não definido.

- [ ] **Step 3: Implementar**

`parsePrecoCentavos`: remover `R$` e espaços; aceitar apenas dígitos, `.` e `,`; se houver `.`, ele só vale como milhar quando cada grupo após ele tiver exatamente 3 dígitos, senão retornar `null`; `,` é decimal com 1 ou 2 dígitos (1 dígito é completado com zero); resultado é `int`, negativo ou vazio retorna `null`. `formatarPreco`: dividir por 100 e formatar com `NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$')`.

- [ ] **Step 4: Rodar e ver passar**

Run: `flutter test test/domain/preco_test.dart`
Expected: PASS em todos os casos.

- [ ] **Step 5: Commit**

```bash
git add lib/domain/regras.dart test/domain/preco_test.dart
git commit -m "feat: conversão de preço entre texto e centavos"
```

---

### Task 4: Validade e regra de vínculo

**Files:**
- Modify: `lib/domain/regras.dart`
- Test: `test/domain/validade_test.dart`

**Interfaces:**
- Produces: `bool produtoVencido(String validade, DateTime hoje)` e `String? validarAplicacao({required Produto produto, required DateTime data, required DateTime hoje})`, retornando `null` quando permitido ou a mensagem exata de recusa.

- [ ] **Step 1: Escrever os testes**

```dart
final hoje = DateTime(2026, 11, 26);
expect(produtoVencido('2026-11-25', hoje), isTrue);
expect(produtoVencido('2026-11-26', hoje), isFalse);  // vence hoje, vale
expect(produtoVencido('2026-11-27', hoje), isFalse);

final valido = Produto(nome: 'X', lote: 'L', validade: '2026-12-01', precoCentavos: 100, criadoEm: '2026-11-01T00:00:00');
final vencido = Produto(nome: 'Y', lote: 'L', validade: '2026-11-25', precoCentavos: 100, criadoEm: '2026-11-01T00:00:00');
expect(validarAplicacao(produto: valido, data: hoje, hoje: hoje), isNull);
expect(validarAplicacao(produto: vencido, data: hoje, hoje: hoje),
    'Produto vencido — não pode ser vinculado.');
expect(validarAplicacao(produto: valido, data: DateTime(2026, 11, 27), hoje: hoje),
    'Data da aplicação não pode ser futura.');
expect(validarAplicacao(produto: valido, data: DateTime(2026, 12, 2), hoje: hoje),
    'Produto vence antes da data da aplicação.');
```

- [ ] **Step 2: Rodar e ver falhar** — `flutter test test/domain/validade_test.dart` → FAIL.

- [ ] **Step 3: Implementar as duas funções**

Comparar por data (ano, mês, dia), ignorando hora. Ordem das checagens em `validarAplicacao`: vencido hoje → futuro → posterior à validade. Mensagens exatamente como nos testes.

- [ ] **Step 4: Rodar e ver passar** — `flutter test test/domain/validade_test.dart` → PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/domain/regras.dart test/domain/validade_test.dart
git commit -m "feat: regra de validade e recusa de vínculo vencido"
```

---

### Task 5: Validações de cadastro e de agendamento

**Files:**
- Modify: `lib/domain/regras.dart`
- Test: `test/domain/validacoes_test.dart`

**Interfaces:**
- Produces: `String? validarPaciente({required String nome})`, `String? validarProduto({required String nome, required String lote, required String validade, required int? precoCentavos})`, `String? validarAgendamento({required DateTime dataHora, required bool horarioOcupado, required DateTime hoje})`.

- [ ] **Step 1: Escrever os testes**

```dart
expect(validarPaciente(nome: '   '), 'Informe o nome do paciente.');
expect(validarPaciente(nome: 'Ana'), isNull);

expect(validarProduto(nome: '', lote: 'L', validade: '2027-01-01', precoCentavos: 100), 'Informe o nome do produto.');
expect(validarProduto(nome: 'X', lote: ' ', validade: '2027-01-01', precoCentavos: 100), 'Informe o lote.');
expect(validarProduto(nome: 'X', lote: 'L', validade: '31/12/2027', precoCentavos: 100), 'Data de validade inválida.');
expect(validarProduto(nome: 'X', lote: 'L', validade: '2027-01-01', precoCentavos: null), 'Informe o preço.');
expect(validarProduto(nome: 'X', lote: 'L', validade: '2027-01-01', precoCentavos: 100), isNull);

final hoje = DateTime(2026, 11, 26);
expect(validarAgendamento(dataHora: DateTime(2026, 11, 25, 9), horarioOcupado: false, hoje: hoje),
    'Agendamento não pode ser no passado.');
expect(validarAgendamento(dataHora: DateTime(2026, 11, 26, 9), horarioOcupado: true, hoje: hoje),
    'Já existe agendamento nesse horário para este paciente.');
expect(validarAgendamento(dataHora: DateTime(2026, 11, 26, 9), horarioOcupado: false, hoje: hoje), isNull);
```

- [ ] **Step 2: Rodar e ver falhar** — `flutter test test/domain/validacoes_test.dart` → FAIL.

- [ ] **Step 3: Implementar** — `nome.trim().isEmpty` para obrigatórios; validade só aceita `YYYY-MM-DD` e data real (`DateTime.tryParse` após checagem de formato); agendamento compara por data e usa `horarioOcupado`.

- [ ] **Step 4: Rodar e ver passar** — PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/domain/regras.dart test/domain/validacoes_test.dart
git commit -m "feat: validações de paciente, produto e agendamento"
```

---

### Task 6: Banco e schema v1

**Files:**
- Create: `lib/data/db.dart`
- Modify: `pubspec.yaml` (deps `sqflite`, `path`; dev `sqflite_common_ffi`)
- Test: `test/data/db_test.dart`

**Interfaces:**
- Produces: `Future<Database> abrirBanco({String? caminho})`, `const int versaoSchema = 1`, e `class DependenciaExistenteError implements Exception` (arquivo `lib/domain/erros.dart`), usada pelas Tasks 7, 8 e 10.

- [ ] **Step 1: Escrever o teste do schema**

```dart
setUpAll(() { sqfliteFfiInit(); databaseFactory = databaseFactoryFfi; });
test('abrirBanco cria as quatro tabelas na versão 1', () async {
  final db = await abrirBanco(caminho: inMemoryDatabasePath);
  expect(await db.getVersion(), 1);
  final nomes = (await db.query('sqlite_master', where: "type='table'"))
      .map((r) => r['name']).toSet();
  expect(nomes.containsAll({'pacientes','produtos','agendamentos','aplicacoes'}), isTrue);
});
test('produto aceita apenas preço não negativo', () async {
  final db = await abrirBanco(caminho: inMemoryDatabasePath);
  await expectLater(db.insert('produtos', {
    'nome':'X','lote':'L','validade':'2027-01-01','preco_centavos':-1,'criado_em':'2026-11-26T10:00:00'
  }), throwsA(isA<DatabaseException>()));
});
```

- [ ] **Step 2: Rodar e ver falhar** — `flutter test test/data/db_test.dart` → FAIL.

- [ ] **Step 3: Implementar**

`abrirBanco` usa `getDatabasesPath()` + `path.join` quando `caminho` é nulo; `onCreate` executa os quatro `CREATE TABLE` e os dois `CREATE INDEX` da spec, verbatim, incluindo `CHECK (preco_centavos >= 0)` e `ON DELETE RESTRICT`; `onUpgrade` vazio para v1. `DependenciaExistenteError` carrega a mensagem `'Registro possui histórico e não pode ser excluído.'`.

- [ ] **Step 4: Rodar e ver passar** — PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/data/db.dart lib/domain/erros.dart pubspec.yaml pubspec.lock test/data/db_test.dart
git commit -m "feat: schema SQLite v1 com quatro tabelas"
```

---

### Task 7: Repositório de pacientes

**Files:**
- Create: `lib/data/pacientes_repo.dart`
- Test: `test/data/pacientes_repo_test.dart`

**Interfaces:**
- Consumes: `abrirBanco`, `Paciente`, `validarPaciente`, `DependenciaExistenteError`.
- Produces: `class PacientesRepo` com `PacientesRepo(Database db)`, `Future<int> criar(Paciente p)`, `Future<List<Paciente>> listar({String busca = ''})`, `Future<void> atualizar(Paciente p)`, `Future<void> excluir(int id)`.

- [ ] **Step 1: Escrever os testes**

```dart
test('criar e listar devolve o paciente salvo', ...);
test('busca ignora acento e maiúsculas', () async {
  await repo.criar(Paciente(nome: 'Ana Carla Rosolem', criadoEm: agora));
  expect((await repo.listar(busca: 'ana carla')).length, 1);
  expect((await repo.listar(busca: 'ROSOLEM')).length, 1);
});
test('busca em branco devolve todos', () async {
  expect((await repo.listar(busca: '   ')).length, 2);
});
test('excluir paciente com agendamento lança DependenciaExistenteError', ...);
test('excluir paciente sem histórico remove', ...);
```

- [ ] **Step 2: Rodar e ver falhar** — FAIL.

- [ ] **Step 3: Implementar**

Listar ordena por `nome COLLATE NOCASE`; busca compara com `nome` normalizado por `trim().toLowerCase()` em Dart (buscar todos e filtrar, já que SQLite não remove acentos sem extensão); `excluir` captura `DatabaseException` de FK e lança `DependenciaExistenteError`.

- [ ] **Step 4: Rodar e ver passar** — PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/data/pacientes_repo.dart test/data/pacientes_repo_test.dart
git commit -m "feat: repositório de pacientes com busca e proteção de histórico"
```

---

### Task 8: Repositório de produtos

**Files:**
- Create: `lib/data/produtos_repo.dart`
- Test: `test/data/produtos_repo_test.dart`

**Interfaces:**
- Consumes: `abrirBanco`, `Produto`, `produtoVencido`, `DependenciaExistenteError`.
- Produces: `class ProdutosRepo` com `ProdutosRepo(Database db, {DateTime Function() agora})`, `Future<int> criar(Produto p)`, `Future<List<Produto>> listar()`, `Future<void> atualizar(Produto p)`, `Future<void> excluir(int id)`, `int contarVencidos(List<Produto> produtos)`.

- [ ] **Step 1: Escrever os testes**

```dart
test('listar devolve vencidos e válidos (a tela decide como exibir)', ...);
test('contarVencidos com hoje injetado conta só validade < hoje', () async {
  expect(repo.contarVencidos(await repo.listar()), 1);  // seed com 1 vencido, 1 vence hoje
});
test('excluir produto aplicado lança DependenciaExistenteError', ...);
test('preço negativo é recusado pelo CHECK', ...);  // throwsA(isA<DatabaseException>())
```

- [ ] **Step 2: Rodar e ver falhar** — FAIL.

- [ ] **Step 3: Implementar** — `agora` injetável com padrão `DateTime.now`; ordenação por `validade` ascendente; exclusão como na Task 7.

- [ ] **Step 4: Rodar e ver passar** — PASS.

- [ ] **Step 5: Commit** — `feat: repositório de produtos com contagem de vencidos`.

---

### Task 9: Repositório de agendamentos

**Files:**
- Create: `lib/data/agendamentos_repo.dart`
- Test: `test/data/agendamentos_repo_test.dart`

**Interfaces:**
- Consumes: `abrirBanco`, `Agendamento`, `validarAgendamento`.
- Produces: `class AgendamentosRepo` com `AgendamentosRepo(Database db, {DateTime Function() agora})`, `Future<int> criar(Agendamento a)`, `Future<List<Agendamento>> listarPorData(DateTime dia)`, `Future<List<Agendamento>> listarProximos()`, `Future<void> excluir(int id)`, `Future<bool> horarioOcupado(int pacienteId, DateTime dataHora)`, e `class ConflitoHorarioError implements Exception` em `lib/domain/erros.dart`.

- [ ] **Step 1: Escrever os testes**

```dart
test('criar recusa horário duplicado do mesmo paciente', () async {
  await repo.criar(Agendamento(pacienteId: 1, dataHora: '2026-11-27T09:00', criadoEm: agora));
  await expectLater(
    repo.criar(Agendamento(pacienteId: 1, dataHora: '2026-11-27T09:00', criadoEm: agora)),
    throwsA(isA<ConflitoHorarioError>()));
});
test('mesmo horário para pacientes diferentes é permitido', ...);
test('listarPorData filtra pelo dia', ...);
test('listarProximos começa em hoje e vem ordenado', ...);
```

- [ ] **Step 2: Rodar e ver falhar** — FAIL.

- [ ] **Step 3: Implementar** — `criar` consulta `horarioOcupado` antes do insert e lança `ConflitoHorarioError`; datas comparadas como texto ISO, `listarPorData` usa `LIKE '$dia%'`; `listarProximos` usa `data_hora >= hoje` ordenado asc.

- [ ] **Step 4: Rodar e ver passar** — PASS.

- [ ] **Step 5: Commit** — `feat: repositório de agendamentos com bloqueio de duplicidade`.

---

### Task 10: Repositório de aplicações

**Files:**
- Create: `lib/data/aplicacoes_repo.dart`
- Test: `test/data/aplicacoes_repo_test.dart`

**Interfaces:**
- Consumes: `abrirBanco`, `Aplicacao`, `Produto`, `validarAplicacao`, `DependenciaExistenteError`.
- Produces: `class AplicacoesRepo` com `AplicacoesRepo(Database db, {DateTime Function() agora})`, `Future<int> criar({required int pacienteId, required Produto produto, required DateTime data, String? observacoes})`, `Future<List<Aplicacao>> listarPorPaciente(int pacienteId)`, e `class ProdutoVencidoError implements Exception` em `lib/domain/erros.dart`.

- [ ] **Step 1: Escrever os testes**

```dart
test('criar recusa produto vencido mesmo chamado direto', () async {
  await expectLater(
    repo.criar(pacienteId: 1, produto: vencido, data: hoje),
    throwsA(isA<ProdutoVencidoError>()));
});
test('criar recusa data futura', ...);            // ArgumentError com a mensagem da Task 4
test('criar aceita produto que vence hoje', ...); // hoje injetado
test('listarPorPaciente devolve só as do paciente', ...);
test('excluir produto aplicado lança DependenciaExistenteError', ...);
```

- [ ] **Step 2: Rodar e ver falhar** — FAIL.

- [ ] **Step 3: Implementar** — `criar` chama `validarAplicacao` primeiro e converte cada recusa no erro correspondente: `ProdutoVencidoError` para vencido, `ArgumentError(mensagem)` para os demais.

- [ ] **Step 4: Rodar e ver passar** — PASS.

- [ ] **Step 5: Commit** — `feat: repositório de aplicações com dupla barreira de validade`.

---

### Task 11: Shell do app e tela Início

**Files:**
- Create: `lib/main.dart` (substitui o template), `lib/app.dart`, `lib/ui/inicio/inicio_page.dart`, `lib/ui/inicio/inicio_controller.dart`
- Modify: `pubspec.yaml` (dep `provider`, `intl`)

**Interfaces:**
- Consumes: repositórios das Tasks 7–10 e `abrirBanco`.
- Produces: `class ClinicaApp extends StatelessWidget`, rotas nomeadas `'/'`, `'/pacientes'`, `'/agendamentos'`, `'/produtos'`; `class InicioController extends ChangeNotifier` com `int pacientes`, `int agendamentosHoje`, `int produtosVencidos`, `Future<void> carregar()`.

- [ ] **Step 1: Escrever o widget test da tela Início**

```dart
testWidgets('Início mostra os três contadores', (tester) async {
  await tester.pumpWidget(MaterialApp(home: InicioPage(controller: fake)));
  expect(find.text('Pacientes'), findsOneWidget);
  expect(find.text('Agendamentos hoje'), findsOneWidget);
  expect(find.text('Produtos vencidos'), findsOneWidget);
});
```
Onde `fake` é um `InicioController` com valores fixos.

- [ ] **Step 2: Rodar e ver falhar** — FAIL.

- [ ] **Step 3: Implementar** — `main()` abre o banco, cria os repositórios, injeta via `MultiProvider`; `ClinicaApp` configura tema Material 3 com `ColorScheme.fromSeed`, `localizationsDelegates` pt-BR e o `intl` inicializado; `InicioPage` mostra três cartões + atalhos de navegação.

- [ ] **Step 4: Rodar e ver passar** — PASS; `flutter analyze` sem erros.

- [ ] **Step 5: Commit** — `feat: shell do app, tema e contadores da tela inicial`.

---

### Task 12: Tela de pacientes

**Files:**
- Create: `lib/ui/pacientes/pacientes_page.dart`, `lib/ui/pacientes/paciente_form_page.dart`, `lib/ui/pacientes/pacientes_controller.dart`

**Interfaces:**
- Consumes: `PacientesRepo`, `validarPaciente`.
- Produces: `PacientesController` com `List<Paciente> lista`, `String busca`, `Future<void> carregar()`, `Future<String?> salvar(Paciente p)` (retorna mensagem de erro ou `null`), `Future<String?> excluir(int id)`.

- [ ] **Step 1: Escrever o teste do controller**

```dart
test('salvar com nome em branco devolve mensagem e não grava', () async {
  expect(await c.salvar(Paciente(nome: '  ', criadoEm: agora)), 'Informe o nome do paciente.');
  expect(c.lista, isEmpty);
});
test('busca vazia lista todos; busca preenchida filtra', ...);
```

- [ ] **Step 2: Rodar e ver falhar** — FAIL.

- [ ] **Step 3: Implementar** — lista com `SearchBar`, `ListTile` por paciente, FAB "Novo paciente"; formulário com nome obrigatório, telefone, nascimento (date picker), observações; exclusão com `AlertDialog` que mostra a mensagem de `DependenciaExistenteError` quando houver histórico.

- [ ] **Step 4: Rodar e ver passar** — PASS.

- [ ] **Step 5: Commit** — `feat: cadastro, lista, busca e exclusão de pacientes`.

---

### Task 13: Detalhe do paciente

**Files:**
- Create: `lib/ui/pacientes/paciente_detalhe_page.dart`

**Interfaces:**
- Consumes: `AgendamentosRepo`, `AplicacoesRepo`, `ProdutosRepo`, `Paciente`.
- Produces: rota `'/paciente'` com argumento `Paciente`; botão "Vincular produto" que navega para `'/vincular'` (Task 16).

- [ ] **Step 1: Escrever o widget test**

```dart
testWidgets('detalhe lista agendamentos e aplicações do paciente', (tester) async { ... });
testWidgets('detalhe mostra estado vazio quando não há aplicações', (tester) async { ... });
```

- [ ] **Step 2: Rodar e ver falhar** — FAIL.

- [ ] **Step 3: Implementar** — cabeçalho com nome/telefone, seções "Agendamentos" (data e hora) e "Aplicações" (produto, lote, data), ambas com texto de vazio claro; FAB "Vincular produto".

- [ ] **Step 4: Rodar e ver passar** — PASS.

- [ ] **Step 5: Commit** — `feat: detalhe do paciente com histórico de agendamentos e aplicações`.

---

### Task 14: Tela de agendamentos

**Files:**
- Create: `lib/ui/agendamentos/agendamentos_page.dart`, `lib/ui/agendamentos/agendamento_form_page.dart`, `lib/ui/agendamentos/agendamentos_controller.dart`

**Interfaces:**
- Consumes: `AgendamentosRepo`, `PacientesRepo`, `validarAgendamento`, `ConflitoHorarioError`.
- Produces: `AgendamentosController` com `Future<void> carregar()`, `Map<String, List<Agendamento>> porDia`, `Future<String?> salvar(int pacienteId, DateTime dataHora)`.

- [ ] **Step 1: Escrever os testes do controller**

```dart
test('salvar no passado devolve a mensagem de validação', ...);
test('salvar horário duplicado devolve a mensagem de conflito', ...);
test('porDia agrupa por data ISO e ordena', ...);
```

- [ ] **Step 2: Rodar e ver falhar** — FAIL.

- [ ] **Step 3: Implementar** — lista agrupada por dia com cabeçalho de data em pt-BR ("Hoje", "Amanhã" ou `dd/MM`), FAB "Novo agendamento" com seletor de paciente e `showDatePicker` + `showTimePicker`; erros exibidos em `SnackBar`.

- [ ] **Step 4: Rodar e ver passar** — PASS.

- [ ] **Step 5: Commit** — `feat: agenda agrupada por dia com novo agendamento`.

---

### Task 15: Tela de produtos

**Files:**
- Create: `lib/ui/produtos/produtos_page.dart`, `lib/ui/produtos/produto_form_page.dart`, `lib/ui/produtos/produtos_controller.dart`

**Interfaces:**
- Consumes: `ProdutosRepo`, `validarProduto`, `parsePrecoCentavos`, `formatarPreco`, `produtoVencido`.
- Produces: `ProdutosController` com `List<Produto> lista`, `Future<void> carregar()`, `Future<String?> salvar({required String nome, required String lote, required String validade, required String precoTexto})`.

- [ ] **Step 1: Escrever os testes**

```dart
testWidgets('lista marca produto vencido e não marca o que vence hoje', (tester) async { ... });
test('salvar com preço inválido devolve "Informe o preço." e não grava', ...);
test('salvar converte "1.234,56" em 123456 centavos', ...);
```

- [ ] **Step 2: Rodar e ver falhar** — FAIL.

- [ ] **Step 3: Implementar** — `Chip`/selo "VENCIDO" em vermelho apenas quando `validade < hoje`; validade exibida em `dd/MM/yyyy`; preço com `formatarPreco`; formulário com máscara leve de preço e `showDatePicker` para validade.

- [ ] **Step 4: Rodar e ver passar** — PASS.

- [ ] **Step 5: Commit** — `feat: cadastro e lista de produtos com destaque de vencido`.

---

### Task 16: Tela de vincular produto

**Files:**
- Create: `lib/ui/vincular/vincular_page.dart`, `lib/ui/vincular/vincular_controller.dart`
- Modify: `lib/app.dart` (registrar a rota `'/vincular'`)

**Interfaces:**
- Consumes: `ProdutosRepo`, `AplicacoesRepo`, `validarAplicacao`, `ProdutoVencidoError`.
- Produces: `VincularController` com `List<Produto> produtos`, `Future<void> carregar()`, `Future<String?> salvar({required int pacienteId, required Produto produto, required DateTime data})`.

- [ ] **Step 1: Escrever os testes**

```dart
testWidgets('seletor mostra produto vencido desabilitado com selo', (tester) async {
  await tester.pumpWidget(... VincularPage(paciente: ana, controller: c) ...);
  expect(find.text('VENCIDO — não pode ser vinculado'), findsOneWidget);
  final tile = tester.widget<ListTile>(find.text('Produto vencido').hitTestable());
  expect(tile.enabled, isFalse);
});
test('salvar com produto vencido devolve a mensagem sem gravar', ...);
test('salvar válido grava com a data escolhida', ...);
```

- [ ] **Step 2: Rodar e ver falhar** — FAIL.

- [ ] **Step 3: Implementar** — lista de produtos com vencidos **presentes e desabilitados** (nunca ocultos), data padrão hoje, campo de observação, botão salvar desabilitado enquanto não houver produto válido selecionado; erro de serviço exibido em `SnackBar`.

- [ ] **Step 4: Rodar e ver passar** — PASS.

- [ ] **Step 5: Commit** — `feat: vincular produto ao paciente com vencidos visíveis e bloqueados`.

---

### Task 17: Seed de demonstração

**Files:**
- Create: `lib/data/seed.dart`
- Test: `test/data/seed_test.dart`

**Interfaces:**
- Consumes: os quatro repositórios.
- Produces: `Future<void> semearDemo(Database db, {DateTime Function() agora})`, idempotente (não duplica se `pacientes` já tem linhas).

- [ ] **Step 1: Escrever o teste**

```dart
test('semearDemo cria 5 pacientes, 6 produtos com 2 vencidos, 3 agendamentos e 2 aplicações', ...);
test('semearDemo duas vezes não duplica', ...);
```

- [ ] **Step 2: Rodar e ver falhar** — FAIL.

- [ ] **Step 3: Implementar** — dados fictícios com nomes claramente inventados ("Maria Teste Silva", "João Exemplo Souza"), produtos com um vencido, um vencendo hoje, um válido, versões relativas a `agora()`.

- [ ] **Step 4: Rodar e ver passar** — PASS.

- [ ] **Step 5: Commit** — `feat: seed de demonstração idempotente`.

---

### Task 18: Build de release e verificação no aparelho

**Files:**
- Create: `docs/demo-roteiro.md`
- Modify: `lib/main.dart` (seed ligado por `--dart-define=SEED=true`)

**Interfaces:**
- Consumes: tudo acima.
- Produces: APK de release instalável e roteiro de apresentação.

- [ ] **Step 1: Ligar o seed por define**

`const bool.fromEnvironment('SEED')` → se verdadeiro, chama `semearDemo` após abrir o banco. Sem o define, app começa vazio.

- [ ] **Step 2: Rodar a suíte completa**

Run: `flutter test && flutter analyze`
Expected: todos os testes PASS, analyze sem issues.

- [ ] **Step 3: Gerar o APK de release**

Run: `flutter build apk --release --dart-define=SEED=true`
Expected: `✓ Built build/app/outputs/flutter-apk/app-release.apk` e `ls -lh` mostra o arquivo.

- [ ] **Step 4: Confirmar que o APK não pede rede**

Run: `~/android-sdk/cmdline-tools/latest/bin/apkanalyzer manifest permissions build/app/outputs/flutter-apk/app-release.apk`
Expected: lista vazia ou sem `android.permission.INTERNET`. Se `INTERNET` aparecer, ele veio de `android/app/src/debug/AndroidManifest.xml` — conferir que o build é `--release` antes de mexer em qualquer manifesto.

- [ ] **Step 5: Instalar e verificar no aparelho**

Run: `adb install -r build/app/outputs/flutter-apk/app-release.apk` (com o S25 FE em depuração USB) ou envio do APK por arquivo.
Verificar manualmente, em ordem: abre sem internet; lista mostra 5 pacientes; cadastrar paciente novo; criar agendamento para amanhã; abrir detalhe; abrir "Vincular produto"; **conferir que o produto vencido aparece desabilitado com o selo**; vincular um produto válido; conferir o registro no histórico; tentar excluir o paciente e ver a recusa explicada.

- [ ] **Step 6: Escrever o roteiro da apresentação**

`docs/demo-roteiro.md` com a sequência acima em 6 passos e o ponto de destaque: a regra do vencido sendo recusada na tela.

- [ ] **Step 7: Commit**

```bash
git add docs/demo-roteiro.md lib/main.dart
git commit -m "chore: build de release com seed e roteiro de demonstração"
```
