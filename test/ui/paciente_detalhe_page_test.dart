import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:clinica_app/data/agendamentos_repo.dart';
import 'package:clinica_app/data/aplicacoes_repo.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/produtos_repo.dart';
import 'package:clinica_app/domain/modelos.dart';
import 'package:clinica_app/ui/pacientes/paciente_detalhe_page.dart';

void main() {
  const agora = '2026-11-26T10:00:00';
  late Database db;
  late Paciente ana;
  late AgendamentosRepo agendamentosRepo;
  late AplicacoesRepo aplicacoesRepo;
  late ProdutosRepo produtosRepo;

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
    final produtoId = await db.insert('produtos', {
      'nome': 'Ácido Hialurônico',
      'lote': 'L-001',
      'validade': '2027-03-31',
      'preco_centavos': 1250,
      'criado_em': agora,
    });
    await db.insert('agendamentos', {
      'paciente_id': pacienteId,
      'data_hora': '2026-11-27T09:30',
      'criado_em': agora,
    });
    await db.insert('aplicacoes', {
      'paciente_id': pacienteId,
      'produto_id': produtoId,
      'data': '2026-11-26',
      'criado_em': agora,
    });
    agendamentosRepo = AgendamentosRepo(db);
    aplicacoesRepo = AplicacoesRepo(db);
    produtosRepo = ProdutosRepo(db);
  });

  tearDown(() async => db.close());

  Future<void> abrirDetalhe(
    WidgetTester tester, {
    Future<void> Function()? aoVincular,
    Future<Paciente?> Function()? aoEditar,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PacienteDetalhePage(
          paciente: ana,
          agendamentosRepo: agendamentosRepo,
          aplicacoesRepo: aplicacoesRepo,
          produtosRepo: produtosRepo,
          aoVincular: aoVincular,
          aoEditar: aoEditar,
        ),
      ),
    );
    // I/O de banco real dentro de testWidgets: o relógio do teste é falso, então a
    // consulta só avança em runAsync antes do pump que reconstrói a tela.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
  }

  testWidgets('detalhe lista agendamentos e aplicações do paciente', (tester) async {
    await abrirDetalhe(tester);

    expect(find.text('Ana Carla'), findsOneWidget);
    expect(find.text('14 99999-0000'), findsOneWidget);
    expect(find.text('27/11/2026 09:30'), findsOneWidget);
    expect(find.textContaining('Ácido Hialurônico'), findsOneWidget);
    expect(find.textContaining('L-001'), findsOneWidget);
    expect(find.text('26/11/2026'), findsOneWidget);
  });

  testWidgets('detalhe mostra estado vazio quando não há histórico', (tester) async {
    await tester.runAsync(() async {
      await db.delete('aplicacoes');
      await db.delete('agendamentos');
    });

    await abrirDetalhe(tester);

    expect(find.text('Nenhum agendamento registrado.'), findsOneWidget);
    expect(find.text('Nenhum produto aplicado.'), findsOneWidget);
  });

  testWidgets('editar atualiza o nome exibido sem reabrir a tela', (tester) async {
    final renomeada = Paciente(
      id: ana.id,
      nome: 'Ana Carla Rosolem',
      telefone: ana.telefone,
      criadoEm: agora,
    );
    await abrirDetalhe(tester, aoEditar: () async => renomeada);

    await tester.tap(find.byTooltip('Editar'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();

    expect(find.text('Ana Carla Rosolem'), findsOneWidget);
    expect(find.text('Ana Carla'), findsNothing);
  });

  testWidgets('botão Vincular produto avisa a tela de destino', (tester) async {
    var pediuVinculo = 0;
    await abrirDetalhe(tester, aoVincular: () async {
      pediuVinculo++;
    });

    await tester.tap(find.text('Vincular produto'));
    await tester.pump();

    expect(pediuVinculo, 1);
  });
}
