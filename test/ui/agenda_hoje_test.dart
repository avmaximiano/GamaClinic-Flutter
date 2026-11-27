import 'package:clinica_app/data/agendamentos_repo.dart';
import 'package:clinica_app/data/aplicacoes_repo.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/pacientes_repo.dart';
import 'package:clinica_app/data/produtos_repo.dart';
import 'package:clinica_app/domain/modelos.dart';
import 'package:clinica_app/rotas.dart';
import 'package:clinica_app/ui/agenda_hoje/agenda_hoje_controller.dart';
import 'package:clinica_app/ui/agenda_hoje/agenda_hoje_page.dart';
import 'package:clinica_app/ui/pacientes/paciente_detalhe_page.dart';
import 'package:clinica_app/ui/pacientes/pacientes_controller.dart';
import 'package:clinica_app/ui/vincular/vincular_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final hoje = DateTime(2026, 11, 27, 10);
  late Database db;
  late AgendamentosRepo repo;
  late PacientesRepo pacientes;
  late AgendaHojeController controller;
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
      nome: 'Ana Teste', criadoEm: hoje.toIso8601String()));
    controller = AgendaHojeController(repo, pacientes, agora: () => hoje);
  });
  tearDown(() async {
    controller.dispose();
    await db.close();
  });

  Future<int> cadastrar(String data) => repo.criar(Agendamento(
    pacienteId: ana, dataHora: data, criadoEm: hoje.toIso8601String()));

  Future<void> dias() async {
    await cadastrar('2026-11-28T13:00');
    await cadastrar('2026-11-27T16:30');
    await cadastrar('2026-11-26T07:00');
    await cadastrar('2026-11-27T08:15');
  }

  Future<void> esperar(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  test('carregar traz só os agendamentos de hoje, em ordem de horário', () async {
    await dias();
    expect(controller.carregando, isTrue);
    await controller.carregar();
    expect(controller.carregando, isFalse);
    expect(controller.agendamentos.map((a) => a.dataHora),
      ['2026-11-27T08:15', '2026-11-27T16:30']);
  });

  test('pacienteDe devolve o paciente do agendamento', () async {
    await cadastrar('2026-11-27T09:00');
    await controller.carregar();
    final paciente = controller.pacienteDe(controller.agendamentos.single.pacienteId);
    expect(paciente!.id, ana);
    expect(paciente.nome, 'Ana Teste');
    expect(controller.pacienteDe(-1), isNull);
  });

  testWidgets('lista mostra hora e nome e omite outros dias', (tester) async {
    await tester.runAsync(dias);
    await tester.pumpWidget(MaterialApp(home: AgendaHojePage(controller: controller)));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await esperar(tester);
    expect(find.text('Agendamentos de hoje'), findsOneWidget);
    expect(find.text('Ana Teste'), findsNWidgets(2));
    expect(find.text('07:00'), findsNothing);
    expect(find.text('13:00'), findsNothing);
    expect(tester.getTopLeft(find.text('08:15')).dy,
      lessThan(tester.getTopLeft(find.text('16:30')).dy));
    final primeiro = controller.agendamentos.first;
    expect(find.byKey(Key('hoje-agendamento-${primeiro.id}')), findsOneWidget);
    await tester.tap(find.text('08:15'));
    await tester.tap(find.byTooltip('Vincular produto').first);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dia vazio mostra nenhum agendamento para hoje', (tester) async {
    await tester.pumpWidget(MaterialApp(home: AgendaHojePage(controller: controller)));
    await esperar(tester);
    expect(find.text('Nenhum agendamento para hoje.'), findsOneWidget);
    expect(tester.widget<ListView>(find.byType(ListView)).physics,
      isA<AlwaysScrollableScrollPhysics>());
    await tester.runAsync(() => cadastrar('2026-11-27T09:00'));
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await esperar(tester);
    await esperar(tester);
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('Nenhum agendamento para hoje.'), findsNothing);
  });

  testWidgets('rota do Hoje abre o paciente e depois o vínculo', (tester) async {
    await tester.runAsync(() => cadastrar('2026-11-27T09:00'));
    final pc = PacientesController(pacientes);
    addTearDown(pc.dispose);
    final rotas = montarRotas(pacientesRepo: pacientes, pacientesController: pc,
      agendamentosRepo: repo, aplicacoesRepo: AplicacoesRepo(db, agora: () => hoje),
      produtosRepo: ProdutosRepo(db, agora: () => hoje), agora: () => hoje);
    await tester.pumpWidget(MaterialApp(routes: rotas, home: Builder(
      builder: (context) => Scaffold(body: TextButton(
        onPressed: () => Navigator.of(context).pushNamed('/agenda-hoje'),
        child: const Text('Hoje'),
      )),
    )));
    await tester.tap(find.text('Hoje'));
    await esperar(tester);
    await tester.tap(find.text('Ana Teste'));
    await esperar(tester);
    expect(find.byType(PacienteDetalhePage), findsOneWidget);
    expect(tester.widget<PacienteDetalhePage>(find.byType(PacienteDetalhePage)).paciente.id, ana);
    await tester.runAsync(() => db.update('pacientes', {'nome': 'Ana Atualizada'},
      where: 'id = ?', whereArgs: [ana]));
    await tester.pageBack();
    await esperar(tester);
    expect(find.text('Ana Atualizada'), findsOneWidget);
    await tester.tap(find.byTooltip('Vincular produto'));
    await esperar(tester);
    expect(find.byType(VincularPage), findsOneWidget);
    expect(tester.widget<VincularPage>(find.byType(VincularPage)).paciente.id, ana);
    await tester.runAsync(() => db.update('pacientes', {'nome': 'Ana Final'},
      where: 'id = ?', whereArgs: [ana]));
    await tester.pageBack();
    await esperar(tester);
    expect(find.text('Ana Final'), findsOneWidget);
  });
}
