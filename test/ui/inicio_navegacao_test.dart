import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:clinica_app/app.dart';
import 'package:clinica_app/data/agendamentos_repo.dart';
import 'package:clinica_app/data/aplicacoes_repo.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/pacientes_repo.dart';
import 'package:clinica_app/data/produtos_repo.dart';
import 'package:clinica_app/rotas.dart';
import 'package:clinica_app/ui/agendamentos/agendamentos_page.dart';
import 'package:clinica_app/ui/inicio/inicio_controller.dart';
import 'package:clinica_app/ui/inicio/inicio_page.dart';
import 'package:clinica_app/ui/pacientes/pacientes_controller.dart';
import 'package:clinica_app/ui/pacientes/pacientes_page.dart';
import 'package:clinica_app/ui/produtos/produtos_page.dart';

void main() {
  late Database db;
  late Map<String, WidgetBuilder> rotas;
  late InicioController inicio;
  late PacientesController pacientesController;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    await db.insert('pacientes', {
      'nome': 'Ana Teste',
      'criado_em': '2026-11-26T10:00:00',
    });
    final pacientesRepo = PacientesRepo(db);
    inicio = InicioController(
      pacientesRepo: pacientesRepo,
      agendamentosRepo: AgendamentosRepo(db),
      produtosRepo: ProdutosRepo(db),
    );
    pacientesController = PacientesController(pacientesRepo);
    rotas = montarRotas(
      pacientesRepo: pacientesRepo,
      pacientesController: pacientesController,
      agendamentosRepo: AgendamentosRepo(db),
      aplicacoesRepo: AplicacoesRepo(db),
      produtosRepo: ProdutosRepo(db),
    );
  });

  tearDown(() async {
    inicio.dispose();
    pacientesController.dispose();
    await db.close();
  });

  for (final destino in <String, Type>{
    'Pacientes': PacientesPage,
    'Agenda': AgendamentosPage,
    'Produtos': ProdutosPage,
  }.entries) {
    testWidgets('atalho ${destino.key} do Início abre ${destino.value}',
        (tester) async {
      await tester.runAsync(() => inicio.carregar());
      await tester.pumpWidget(
        ClinicaApp(inicioController: inicio, rotas: rotas),
      );
      await tester.pump();

      await tester.tap(find.widgetWithText(ListTile, destino.key));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(destino.value), findsOneWidget);
    });
  }

  testWidgets('atalho sem rota mostra aviso e permanece no Início',
      (tester) async {
    await tester.runAsync(() => inicio.carregar());
    await tester.pumpWidget(ClinicaApp(inicioController: inicio));
    await tester.pump();

    await tester.tap(find.widgetWithText(ListTile, 'Pacientes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Tela em construção.'), findsOneWidget);
    expect(find.byType(InicioPage), findsOneWidget);
    expect(find.byType(PacientesPage), findsNothing);
  });
}
