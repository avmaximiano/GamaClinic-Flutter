import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/agendamentos_repo.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/pacientes_repo.dart';
import 'package:clinica_app/data/produtos_repo.dart';
import 'package:clinica_app/ui/inicio/inicio_controller.dart';
import 'package:clinica_app/ui/inicio/inicio_page.dart';

void main() {
  final hoje = DateTime(2026, 11, 26, 10, 0);
  const agoraIso = '2026-11-26T10:00:00';
  late Database db;
  late InicioController controller;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);

    final ana = await db.insert('pacientes', {'nome': 'Ana', 'criado_em': agoraIso});
    await db.insert('pacientes', {'nome': 'Bruno', 'criado_em': agoraIso});
    await db.insert('agendamentos', {
      'paciente_id': ana,
      'data_hora': '2026-11-26T09:00',
      'criado_em': agoraIso,
    });
    await db.insert('produtos', {
      'nome': 'Vencido',
      'lote': 'L-1',
      'validade': '2026-11-25',
      'preco_centavos': 1000,
      'criado_em': agoraIso,
    });
    await db.insert('produtos', {
      'nome': 'Válido',
      'lote': 'L-2',
      'validade': '2027-01-01',
      'preco_centavos': 2000,
      'criado_em': agoraIso,
    });

    controller = InicioController(
      pacientesRepo: PacientesRepo(db),
      agendamentosRepo: AgendamentosRepo(db, agora: () => hoje),
      produtosRepo: ProdutosRepo(db, agora: () => hoje),
      agora: () => hoje,
    );
    await controller.carregar();
  });

  tearDown(() async => db.close());

  testWidgets('Início mostra os três contadores com os valores do banco', (tester) async {
    await tester.pumpWidget(MaterialApp(home: InicioPage(controller: controller)));

    // "Pacientes" aparece no cartão e no atalho; os outros dois rótulos são únicos.
    expect(find.text('Pacientes'), findsWidgets);
    expect(find.text('Agendamentos hoje'), findsOneWidget);
    expect(find.text('Produtos vencidos'), findsOneWidget);

    expect(
      tester.widget<Text>(find.byKey(const Key('valor-pacientes'))).data,
      '2',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('valor-agendamentos'))).data,
      '1',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('valor-vencidos'))).data,
      '1',
    );
  });

  testWidgets('Início tem atalhos para as três seções', (tester) async {
    await tester.pumpWidget(MaterialApp(home: InicioPage(controller: controller)));

    expect(find.text('Pacientes'), findsWidgets);
    expect(find.text('Agenda'), findsOneWidget);
    expect(find.text('Produtos'), findsOneWidget);
  });
}
