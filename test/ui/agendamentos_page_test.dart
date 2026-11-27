import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/agendamentos_repo.dart';
import 'package:clinica_app/data/aplicacoes_repo.dart';
import 'package:clinica_app/data/pacientes_repo.dart';
import 'package:clinica_app/data/produtos_repo.dart';
import 'package:clinica_app/domain/modelos.dart';
import 'package:clinica_app/rotas.dart';
import 'package:clinica_app/ui/agendamentos/agendamentos_controller.dart';
import 'package:clinica_app/ui/agendamentos/agendamentos_page.dart';
import 'package:clinica_app/ui/pacientes/paciente_detalhe_page.dart';
import 'package:clinica_app/ui/pacientes/pacientes_controller.dart';

void main() {
  final hoje = DateTime(2026, 11, 26, 15);
  late Database db;
  late AgendamentosRepo repo;
  late PacientesRepo pacientes;
  late AgendamentosController controller;
  late int ana;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    repo = AgendamentosRepo(db, agora: () => hoje);
    pacientes = PacientesRepo(db);
    ana = await pacientes.criar(Paciente(
      nome: 'Ana Teste', criadoEm: hoje.toIso8601String(),
    ));
    controller = AgendamentosController(repo, pacientes, agora: () => hoje);
  });
  tearDown(() async {
    controller.dispose();
    await db.close();
  });

  Widget app() => MaterialApp(
    locale: const Locale('pt', 'BR'),
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('pt', 'BR')],
    home: AgendamentosPage(controller: controller),
  );

  Future<void> esperar(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> cadastrar(String data) => repo.criar(Agendamento(
    pacienteId: ana, dataHora: data, criadoEm: hoje.toIso8601String(),
  ));

  testWidgets('novo agendamento aguarda o carregamento dos pacientes', (tester) async {
    await tester.pumpWidget(app());
    expect(tester.widget<FloatingActionButton>(find.byType(FloatingActionButton)).onPressed, isNull);
    await esperar(tester);
    expect(tester.widget<FloatingActionButton>(find.byType(FloatingActionButton)).onPressed, isNotNull);
  });

  testWidgets('lista agrupa Hoje, Amanhã e dd/MM com hora e paciente', (tester) async {
    await tester.runAsync(() async {
      await cadastrar('2026-11-28T10:30');
      await cadastrar('2026-11-27T09:00');
      await cadastrar('2026-11-26T08:15');
    });
    await tester.pumpWidget(app());
    await esperar(tester);
    expect(find.text('Hoje'), findsOneWidget);
    expect(find.text('Amanhã'), findsOneWidget);
    expect(find.text('28/11'), findsOneWidget);
    expect(find.text('08:15'), findsOneWidget);
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('10:30'), findsOneWidget);
    expect(find.text('Ana Teste'), findsNWidgets(3));
    expect(tester.getTopLeft(find.text('Hoje')).dy,
        lessThan(tester.getTopLeft(find.text('Amanhã')).dy));
  });

  testWidgets('lista vazia e novo agendamento com seletores salva no banco', (tester) async {
    await tester.pumpWidget(app());
    await esperar(tester);
    expect(find.text('Nenhum agendamento a partir de hoje.'), findsOneWidget);
    await tester.tap(find.text('Novo agendamento'));
    await esperar(tester);
    await tester.tap(find.byKey(const Key('campo-paciente')));
    await esperar(tester);
    await tester.tap(find.text('Ana Teste').last);
    await esperar(tester);
    await tester.tap(find.byKey(const Key('campo-data')));
    await esperar(tester);
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await esperar(tester);
    await tester.tap(find.byKey(const Key('campo-hora')));
    await esperar(tester);
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await esperar(tester);
    await tester.tap(find.text('Salvar'));
    await esperar(tester);
    await esperar(tester);
    expect(find.text('Salvar'), findsNothing);
    expect(find.byType(AgendamentosPage), findsOneWidget);
    expect(find.text('Hoje'), findsOneWidget);
    expect(find.text('Ana Teste'), findsOneWidget);
    final salvos = await tester.runAsync(() => repo.listarProximos());
    expect(salvos!.single.pacienteId, ana);
    expect(salvos.single.dataHora.substring(0, 10), '2026-11-26');
  });

  testWidgets('formulário exige paciente e data/hora e mostra conflito em SnackBar', (tester) async {
    await tester.pumpWidget(app());
    await esperar(tester);
    await tester.tap(find.text('Novo agendamento'));
    await esperar(tester);
    await tester.tap(find.text('Salvar'));
    await esperar(tester);
    expect(find.text('Selecione o paciente.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('campo-paciente')));
    await esperar(tester);
    await tester.tap(find.text('Ana Teste').last);
    await esperar(tester);
    await tester.tap(find.text('Salvar'));
    await esperar(tester);
    expect(find.text('Selecione a data e a hora.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('campo-data')));
    await esperar(tester);
    await tester.tap(find.text('OK'));
    await esperar(tester);
    await tester.tap(find.byKey(const Key('campo-hora')));
    await esperar(tester);
    await tester.tap(find.text('OK'));
    await esperar(tester);
    // Outra operação ocupa o horário depois de abrir o formulário.
    await tester.runAsync(() => cadastrar('2026-11-26T09:00'));
    await tester.tap(find.text('Salvar'));
    await esperar(tester);
    expect(find.descendant(of: find.byType(SnackBar), matching: find.text(
      'Já existe agendamento nesse horário para este paciente.')), findsOneWidget);
    final salvos = await tester.runAsync(() => repo.listarProximos());
    expect(salvos, hasLength(1));
  });

  testWidgets('sem pacientes explica que é preciso cadastrar antes', (tester) async {
    await tester.runAsync(() => db.delete('pacientes'));
    await tester.pumpWidget(app());
    await esperar(tester);
    await tester.tap(find.text('Novo agendamento'));
    await esperar(tester);
    expect(find.text('Cadastre um paciente antes de agendar.'), findsOneWidget);
  });

  testWidgets('tocar na linha abre o paciente e recarrega', (tester) async {
    await tester.runAsync(() => cadastrar('2026-11-26T09:00'));
    final pc = PacientesController(pacientes);
    addTearDown(pc.dispose);
    final rotas = montarRotas(pacientesRepo: pacientes, pacientesController: pc,
      agendamentosRepo: repo, aplicacoesRepo: AplicacoesRepo(db, agora: () => hoje),
      produtosRepo: ProdutosRepo(db, agora: () => hoje), agora: () => hoje);
    await tester.pumpWidget(MaterialApp(routes: rotas, home: Builder(
      builder: (context) => Scaffold(body: TextButton(
        onPressed: () => Navigator.of(context).pushNamed('/agendamentos'),
        child: const Text('Abrir agenda'),
      )),
    )));
    await tester.tap(find.text('Abrir agenda'));
    await esperar(tester);
    expect(find.text('Hoje'), findsOneWidget);
    await tester.tap(find.text('Ana Teste'));
    await esperar(tester);
    expect(find.byType(PacienteDetalhePage), findsOneWidget);
    expect(tester.widget<PacienteDetalhePage>(find.byType(PacienteDetalhePage)).paciente.id, ana);
    await tester.runAsync(() => db.update('pacientes', {'nome': 'Ana Atualizada'},
      where: 'id = ?', whereArgs: [ana]));
    await tester.pageBack();
    await esperar(tester);
    expect(find.text('Ana Atualizada'), findsOneWidget);
    expect(find.text('Ana Teste'), findsNothing);
  });

  testWidgets('rota /agendamentos abre a agenda real', (tester) async {
    final pc = PacientesController(pacientes);
    addTearDown(pc.dispose);
    final rotas = montarRotas(pacientesRepo: pacientes, pacientesController: pc,
      agendamentosRepo: repo, aplicacoesRepo: AplicacoesRepo(db),
      produtosRepo: ProdutosRepo(db));
    expect(rotas, contains('/agendamentos'));
    await tester.pumpWidget(MaterialApp(routes: rotas, home: Builder(
      builder: (context) => Scaffold(body: TextButton(
        onPressed: () => Navigator.of(context).pushNamed('/agendamentos'),
        child: const Text('Agenda'),
      )),
    )));
    await tester.tap(find.text('Agenda'));
    await esperar(tester);
    expect(find.byType(AgendamentosPage), findsOneWidget);
    expect(find.text('Tela em construção.'), findsNothing);
  });
}
