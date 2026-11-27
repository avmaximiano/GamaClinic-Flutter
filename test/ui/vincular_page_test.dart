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
import 'package:clinica_app/ui/pacientes/paciente_detalhe_page.dart';
import 'package:clinica_app/ui/pacientes/pacientes_controller.dart';
import 'package:clinica_app/ui/vincular/vincular_controller.dart';
import 'package:clinica_app/ui/vincular/vincular_page.dart';

void main() {
  final hoje = DateTime(2026, 11, 26, 15);
  late Database db;
  late Paciente ana;
  late ProdutosRepo produtosRepo;
  late AplicacoesRepo aplicacoesRepo;
  late VincularController controller;
  late Produto valido;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    final id = await db.insert('pacientes', {
      'nome': 'Ana', 'criado_em': hoje.toIso8601String(),
    });
    ana = Paciente(id: id, nome: 'Ana', criadoEm: hoje.toIso8601String());
    produtosRepo = ProdutosRepo(db, agora: () => hoje);
    aplicacoesRepo = AplicacoesRepo(db, agora: () => hoje);
    controller = VincularController(produtosRepo, aplicacoesRepo, agora: () => hoje);
    for (final entry in {'Produto vencido': '2000-01-01',
      'Produto válido': '2099-12-31'}.entries) {
      await produtosRepo.criar(Produto(nome: entry.key, lote: 'L1',
          validade: entry.value, precoCentavos: 1000, quantidadeEmEstoque: 10,
          criadoEm: hoje.toIso8601String()));
    }
    valido = (await produtosRepo.listar()).last;
  });
  tearDown(() async {
    controller.dispose();
    await db.close();
  });

  Future<void> concluirIo(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  Future<void> abrir(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: VincularPage(paciente: ana, controller: controller),
    ));
    await concluirIo(tester);
  }

  FilledButton salvar(WidgetTester tester) => tester.widget<FilledButton>(
    find.widgetWithText(FilledButton, 'Salvar'),
  );

  testWidgets('seletor mostra produto vencido desabilitado com selo', (tester) async {
    await abrir(tester);
    expect(find.text('VENCIDO — não pode ser vinculado'), findsOneWidget);
    final tile = find.ancestor(of: find.text('Produto vencido'),
        matching: find.byType(ListTile));
    expect(tester.widget<ListTile>(tile).enabled, isFalse);
    await tester.tap(find.text('Produto vencido'));
    await tester.pump();
    expect(controller.selecionado, isNull);
    expect(salvar(tester).onPressed, isNull);
  });

  testWidgets('salvar fica desabilitado até escolher produto válido', (tester) async {
    await abrir(tester);
    expect(salvar(tester).onPressed, isNull);
    expect(find.text('26/11/2026'), findsOneWidget);
    await tester.tap(find.text('Produto válido'));
    await tester.pump();
    expect(salvar(tester).onPressed, isNotNull);
    expect(controller.selecionado?.id, valido.id);
  });

  testWidgets('detalhe recarrega o histórico depois de vincular', (tester) async {
    await tester.pumpWidget(MaterialApp(home: PacienteDetalhePage(
      paciente: ana,
      agendamentosRepo: AgendamentosRepo(db),
      aplicacoesRepo: aplicacoesRepo,
      produtosRepo: produtosRepo,
      aoVincular: () async {
        await aplicacoesRepo.criar(quantidade: 1, pacienteId: ana.id!, produto: valido, data: hoje);
      },
    )));
    await concluirIo(tester);
    expect(find.text('Nenhum produto aplicado.'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Vincular produto'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await concluirIo(tester);
    await concluirIo(tester);
    expect(find.text('Produto válido'), findsOneWidget);
    expect(find.text('26/11/2026'), findsOneWidget);
    expect(find.text('Nenhum produto aplicado.'), findsNothing);
  });

  testWidgets('salvar grava observação e retorna true fechando a tela', (tester) async {
    bool? resultado;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      return Scaffold(body: TextButton(onPressed: () async {
        resultado = await Navigator.of(context).push<bool>(MaterialPageRoute(
          builder: (_) => VincularPage(paciente: ana, controller: controller),
        ));
      }, child: const Text('Abrir')));
    })));
    await tester.tap(find.text('Abrir'));
    await tester.pump();
    await concluirIo(tester);
    await tester.tap(find.text('Produto válido'));
    await tester.enterText(find.byWidgetPredicate((w) => w is TextField && w.maxLines == 3), 'Texto livre, sem alteração.');
    await tester.pump();
    await tester.runAsync(() async {
      await tester.ensureVisible(find.text('Salvar'));
      await tester.pump();
      await tester.tap(find.text('Salvar'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await concluirIo(tester);
    await concluirIo(tester);
    expect(find.byType(VincularPage), findsNothing);
    expect(resultado, isTrue);
    final linhas = await tester.runAsync(() => db.query('aplicacoes'));
    expect(linhas!.single['data'], '2026-11-26');
    expect(linhas.single['observacoes'], 'Texto livre, sem alteração.');
  });

  testWidgets('recusa do repositório mostra SnackBar sem fechar a tela', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Produto válido'));
    await tester.pump();
    await tester.runAsync(() => db.update('produtos', {'validade': '2000-01-01'},
        where: 'id = ?', whereArgs: [valido.id]));
    await tester.runAsync(() async {
      await tester.ensureVisible(find.text('Salvar'));
      await tester.pump();
      await tester.tap(find.text('Salvar'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await concluirIo(tester);
    expect(find.byType(VincularPage), findsOneWidget);
    expect(find.text('Produto vencido — não pode ser vinculado.'), findsOneWidget);
    expect(await tester.runAsync(() => db.query('aplicacoes')), isEmpty);
  });

  testWidgets('rota do detalhe abre vínculo e volta com histórico atualizado', (tester) async {
    final pacientesRepo = PacientesRepo(db);
    final pacientesController = PacientesController(pacientesRepo);
    addTearDown(pacientesController.dispose);
    await tester.pumpWidget(MaterialApp(
      routes: montarRotas(pacientesRepo: pacientesRepo,
        pacientesController: pacientesController,
        agendamentosRepo: AgendamentosRepo(db), aplicacoesRepo: aplicacoesRepo,
        produtosRepo: produtosRepo, agora: () => hoje),
      home: Builder(builder: (context) => Scaffold(body: TextButton(
        onPressed: () => Navigator.of(context).pushNamed('/paciente', arguments: ana),
        child: const Text('Abrir paciente'),
      ))),
    ));
    await tester.tap(find.text('Abrir paciente'));
    await tester.pump();
    await concluirIo(tester);
    await tester.tap(find.text('Vincular produto'));
    await tester.pump();
    await concluirIo(tester);
    await concluirIo(tester);
    expect(find.byType(VincularPage), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    await tester.tap(find.text('Produto válido'));
    await tester.pump();
    await tester.runAsync(() async {
      await tester.ensureVisible(find.text('Salvar'));
      await tester.pump();
      await tester.tap(find.text('Salvar'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await concluirIo(tester);
    await concluirIo(tester);
    expect(find.byType(VincularPage), findsNothing);
    expect(find.byType(PacienteDetalhePage), findsOneWidget);
    expect(find.text('Produto válido'), findsOneWidget);
    expect(find.text('Nenhum produto aplicado.'), findsNothing);
  });
}
