import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:clinica_app/data/agendamentos_repo.dart';
import 'package:clinica_app/data/aplicacoes_repo.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/pacientes_repo.dart';
import 'package:clinica_app/data/produtos_repo.dart';
import 'package:clinica_app/domain/modelos.dart';
import 'package:clinica_app/rotas.dart';
import 'package:clinica_app/ui/pacientes/pacientes_controller.dart';

void main() {
  const agora = '2026-11-26T10:00:00';
  final navigatorKey = GlobalKey<NavigatorState>();
  late Database db;
  late Paciente ana;
  late Map<String, WidgetBuilder> rotas;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    final pacienteId = await db.insert('pacientes', {
      'nome': 'Ana Carla',
      'telefone': '14 99999-0000',
      'criado_em': agora,
    });
    ana = Paciente(
      id: pacienteId,
      nome: 'Ana Carla',
      telefone: '14 99999-0000',
      criadoEm: agora,
    );

    final pacientesRepo = PacientesRepo(db);
    rotas = montarRotas(
      pacientesRepo: pacientesRepo,
      pacientesController: PacientesController(pacientesRepo),
      agendamentosRepo: AgendamentosRepo(db),
      aplicacoesRepo: AplicacoesRepo(db),
      produtosRepo: ProdutosRepo(db),
    );
  });

  tearDown(() async => db.close());

  testWidgets('rota /paciente abre o detalhe do paciente recebido', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        routes: rotas,
        home: const Scaffold(body: Text('início')),
      ),
    );

    navigatorKey.currentState!.pushNamed('/paciente', arguments: ana);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();

    expect(find.text('Ana Carla'), findsOneWidget);
    expect(find.text('Vincular produto'), findsOneWidget);
    expect(find.byTooltip('Editar'), findsOneWidget);
  });

  testWidgets('rota /pacientes mostra a lista', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        routes: rotas,
        home: const Scaffold(body: Text('início')),
      ),
    );

    navigatorKey.currentState!.pushNamed('/pacientes');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();

    expect(find.text('Novo paciente'), findsOneWidget);
  });
}
