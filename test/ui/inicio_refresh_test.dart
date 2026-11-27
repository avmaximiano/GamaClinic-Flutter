import 'package:clinica_app/app.dart';
import 'package:clinica_app/data/agendamentos_repo.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/pacientes_repo.dart';
import 'package:clinica_app/data/produtos_repo.dart';
import 'package:clinica_app/domain/modelos.dart';
import 'package:clinica_app/ui/inicio/inicio_controller.dart';
import 'package:clinica_app/ui/inicio/inicio_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final hoje = DateTime(2026, 11, 27, 10);
  late Database db;
  late InicioController controller;
  late AgendamentosRepo repo;
  late int ana;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    final pacientes = PacientesRepo(db);
    ana = await pacientes.criar(Paciente(
      nome: 'Ana', criadoEm: hoje.toIso8601String(),
    ));
    repo = AgendamentosRepo(db, agora: () => hoje);
    await repo.criar(Agendamento(pacienteId: ana,
      dataHora: '2026-11-27T09:00', criadoEm: hoje.toIso8601String()));
    controller = InicioController(pacientesRepo: pacientes,
      agendamentosRepo: repo, produtosRepo: ProdutosRepo(db, agora: () => hoje),
      agora: () => hoje);
    await controller.carregar();
  });
  tearDown(() async {
    controller.dispose();
    await db.close();
  });

  Future<void> esperar(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  String? contador(WidgetTester tester) => tester.widget<Text>(
    find.byKey(const Key('valor-agendamentos'))).data;

  Future<void> segundo() async {
    await repo.criar(Agendamento(pacienteId: ana,
      dataHora: '2026-11-27T11:00', criadoEm: hoje.toIso8601String()));
  }

  testWidgets('voltar de uma rota recarrega os contadores do Início', (tester) async {
    await tester.pumpWidget(ClinicaApp(inicioController: controller, rotas: {
      '/agendamentos': (context) => Scaffold(body: TextButton(
        onPressed: () async {
          await segundo();
          if (context.mounted) Navigator.of(context).pop();
        },
        child: const Text('Inserir e voltar'),
      )),
    }));
    expect(contador(tester), '1');
    await tester.tap(find.text('Agenda'));
    await esperar(tester);
    await tester.runAsync(() => tester.tap(find.text('Inserir e voltar')));
    await esperar(tester);
    await esperar(tester);
    expect(contador(tester), '2');
  });

  testWidgets('voltar do segundo plano recarrega o contador', (tester) async {
    await tester.pumpWidget(MaterialApp(home: InicioPage(controller: controller)));
    expect(contador(tester), '1');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.runAsync(segundo);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await esperar(tester);
    expect(contador(tester), '2');
  });

  testWidgets('card de agendamentos abre a tela Hoje', (tester) async {
    final rotas = <String>[];
    await tester.pumpWidget(MaterialApp(home: InicioPage(controller: controller,
      aoAbrirRota: (rota) async { rotas.add(rota); })));
    await tester.tap(find.byKey(const Key('valor-pacientes')));
    await tester.tap(find.byKey(const Key('valor-vencidos')));
    expect(rotas, isEmpty);
    await tester.tap(find.byKey(const Key('valor-agendamentos')));
    expect(rotas, ['/agenda-hoje']);
    await tester.pumpWidget(MaterialApp(home: InicioPage(controller: controller)));
    await tester.tap(find.byKey(const Key('valor-agendamentos')));
    expect(tester.takeException(), isNull);
  });
}
