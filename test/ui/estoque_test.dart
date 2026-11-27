import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/agendamentos_repo.dart';
import 'package:clinica_app/data/aplicacoes_repo.dart';
import 'package:clinica_app/data/produtos_repo.dart';
import 'package:clinica_app/domain/modelos.dart';
import 'package:clinica_app/ui/produtos/produtos_controller.dart';
import 'package:clinica_app/ui/produtos/produto_form_page.dart';
import 'package:clinica_app/ui/produtos/produtos_page.dart';
import 'package:clinica_app/ui/vincular/vincular_controller.dart';
import 'package:clinica_app/ui/vincular/vincular_page.dart';
import 'package:clinica_app/ui/pacientes/paciente_detalhe_page.dart';

void main() {
  final hoje = DateTime(2026, 11, 26);
  late Database db;
  late ProdutosRepo produtos;
  late AplicacoesRepo aplicacoes;
  late ProdutosController cadastro;
  late VincularController vinculo;
  late Paciente paciente;
  late Produto comSaldo;
  late Produto semSaldo;

  setUpAll(() { sqfliteFfiInit(); databaseFactory = databaseFactoryFfi; });
  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    produtos = ProdutosRepo(db, agora: () => hoje);
    aplicacoes = AplicacoesRepo(db, agora: () => hoje);
    cadastro = ProdutosController(produtos, agora: () => hoje);
    vinculo = VincularController(produtos, aplicacoes, agora: () => hoje);
    final id = await db.insert('pacientes', {'nome': 'Ana', 'criado_em': hoje.toIso8601String()});
    paciente = Paciente(id: id, nome: 'Ana', criadoEm: hoje.toIso8601String());
    for (final saldo in [7, 0]) {
      await produtos.criar(Produto(nome: 'Saldo $saldo', lote: 'L1', validade: '2027-01-01',
        precoCentavos: 100, quantidadeEmEstoque: saldo, criadoEm: hoje.toIso8601String()));
    }
    final lista = await produtos.listar();
    comSaldo = lista.firstWhere((p) => p.quantidadeEmEstoque == 7);
    semSaldo = lista.firstWhere((p) => p.quantidadeEmEstoque == 0);
  });
  tearDown(() async { cadastro.dispose(); vinculo.dispose(); await db.close(); });

  Future<void> esperar(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  test('cadastro salva saldo e recusa quantidade inválida sem gravar', () async {
    for (final texto in ['', '-1', '1.5', 'abc']) {
      expect(await cadastro.salvar(nome: 'Novo', lote: 'L1', validade: '2027-01-01',
        precoTexto: '1', quantidadeTexto: texto), 'Informe a quantidade em estoque.');
    }
    expect(await produtos.listar(), hasLength(2));
    expect(await cadastro.salvar(nome: 'Novo', lote: 'L1', validade: '2027-01-01',
      precoTexto: '1', quantidadeTexto: '12'), isNull);
    expect((await produtos.listar()).firstWhere((p) => p.nome == 'Novo').quantidadeEmEstoque, 12);
    expect(await cadastro.salvar(existente: comSaldo, nome: comSaldo.nome, lote: 'L1',
      validade: comSaldo.validade, precoTexto: '1', quantidadeTexto: '0'), isNull);
    expect((await produtos.buscarPorId(comSaldo.id!))!.quantidadeEmEstoque, 0);
  });

  test('vínculo recusa quantidade acima do saldo e com 2 baixa estoque', () async {
    expect(await vinculo.salvar(pacienteId: paciente.id!, produto: comSaldo, data: hoje,
      quantidadeTexto: '8'), 'Estoque insuficiente: restam 7 unidades.');
    expect(await db.query('aplicacoes'), isEmpty);
    expect((await produtos.buscarPorId(comSaldo.id!))!.quantidadeEmEstoque, 7);
    expect(await vinculo.salvar(pacienteId: paciente.id!, produto: comSaldo, data: hoje,
      quantidadeTexto: '2'), isNull);
    expect((await db.query('aplicacoes')).single['quantidade'], 2);
    expect((await produtos.buscarPorId(comSaldo.id!))!.quantidadeEmEstoque, 5);
  });

  test('vínculo valida datas antes da quantidade e recusa seleção sem saldo', () async {
    vinculo.selecionar(semSaldo);
    expect(vinculo.selecionado, isNull);
    expect(vinculo.quantidadeOk(comSaldo, '2'), isTrue);
    for (final texto in ['', '-1', '1.5', 'abc', '0', '8']) {
      expect(vinculo.quantidadeOk(comSaldo, texto), isFalse);
    }
    expect(await vinculo.salvar(pacienteId: paciente.id!, produto: comSaldo,
      data: hoje.add(const Duration(days: 1)), quantidadeTexto: ''),
      'Data da aplicação não pode ser futura.');
    expect(await vinculo.salvar(pacienteId: paciente.id!, produto: comSaldo,
      data: hoje, quantidadeTexto: ''), 'Informe a quantidade.');
    expect(await vinculo.salvar(pacienteId: paciente.id!, produto: comSaldo,
      data: hoje, quantidadeTexto: '0'), 'A quantidade deve ser pelo menos 1.');
    expect(await db.query('aplicacoes'), isEmpty);
  });

  testWidgets('lista de produtos mostra estoque e o sem estoque', (tester) async {
    await tester.pumpWidget(MaterialApp(home: ProdutosPage(controller: cadastro)));
    await esperar(tester);
    expect(find.text('Estoque: 7 un.'), findsOneWidget);
    final texto = tester.widget<Text>(find.text('Sem estoque'));
    expect(texto.style!.color, Theme.of(tester.element(find.text('Sem estoque'))).colorScheme.error);
  });

  testWidgets('formulário usa saldo existente e novo começa em zero', (tester) async {
    await tester.pumpWidget(MaterialApp(home: ProdutoFormPage(controller: cadastro, produto: comSaldo)));
    final campo = find.byKey(const Key('campo-quantidade-estoque'));
    expect(tester.widget<TextField>(campo).controller!.text, '7');
    expect(tester.widget<TextField>(campo).keyboardType, TextInputType.number);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(home: ProdutoFormPage(controller: cadastro)));
    expect(tester.widget<TextField>(campo).controller!.text, '0');
  });

  testWidgets('formulário recusa estoque inválido em SnackBar sem fechar', (tester) async {
    await tester.pumpWidget(MaterialApp(home: ProdutoFormPage(
      controller: cadastro, produto: comSaldo)));
    await tester.enterText(find.byKey(const Key('campo-quantidade-estoque')), '1,5');
    final botao = find.widgetWithText(FilledButton, 'Salvar');
    await tester.ensureVisible(botao);
    await tester.pump();
    await tester.tap(botao);
    await esperar(tester);
    expect(find.byType(ProdutoFormPage), findsOneWidget);
    expect(find.descendant(of: find.byType(SnackBar),
      matching: find.text('Informe a quantidade em estoque.')), findsOneWidget);
    expect((await tester.runAsync(() => produtos.buscarPorId(comSaldo.id!)))!
      .quantidadeEmEstoque, 7);
  });

  testWidgets('vincular mostra produto sem estoque desabilitado com motivo', (tester) async {
    await tester.pumpWidget(MaterialApp(home: VincularPage(paciente: paciente, controller: vinculo)));
    await esperar(tester);
    expect(tester.widget<ListTile>(find.byKey(Key('produto-${semSaldo.id}'))).enabled, isFalse);
    expect(find.text('SEM ESTOQUE — não pode ser vinculado'), findsOneWidget);
    expect(find.text('Estoque: 0 un.'), findsOneWidget);
    expect(find.text('Estoque: 7 un.'), findsOneWidget);
    await tester.tap(find.text('Saldo 7'));
    await tester.pump();
    final campo = find.byKey(const Key('campo-quantidade'));
    expect(tester.widget<TextField>(campo).controller!.text, '1');
    await tester.enterText(campo, '8');
    await tester.pump();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Salvar')).onPressed, isNull);
    await tester.enterText(campo, '2');
    await tester.pump();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Salvar')).onPressed, isNotNull);
    await tester.ensureVisible(find.text('Saldo 7'));
    await tester.tap(find.text('Saldo 7'));
    await tester.pump();
    expect(tester.widget<TextField>(campo).controller!.text, '1');
  });

  testWidgets('vincular quantidade acima do saldo mostra SnackBar e não fecha', (tester) async {
    await tester.pumpWidget(MaterialApp(home: VincularPage(paciente: paciente, controller: vinculo)));
    await esperar(tester);
    await tester.tap(find.text('Saldo 7'));
    await tester.enterText(find.byKey(const Key('campo-quantidade')), '2');
    await tester.pump();
    await tester.runAsync(() => db.update('produtos', {'quantidade_em_estoque': 1},
      where: 'id = ?', whereArgs: [comSaldo.id]));
    final botao = find.widgetWithText(FilledButton, 'Salvar');
    expect(tester.widget<FilledButton>(botao).onPressed, isNotNull);
    await tester.ensureVisible(botao);
    await tester.pump();
    await tester.tap(botao);
    await esperar(tester);
    expect(find.byType(VincularPage), findsOneWidget);
    expect(find.descendant(of: find.byType(SnackBar),
      matching: find.text('Estoque insuficiente: resta 1 unidade.')), findsOneWidget);
    expect(await tester.runAsync(() => db.query('aplicacoes')), isEmpty);
    expect((await tester.runAsync(() => produtos.buscarPorId(comSaldo.id!)))!.quantidadeEmEstoque, 1);
  });

  testWidgets('histórico mostra a quantidade aplicada', (tester) async {
    await tester.runAsync(() => aplicacoes.criar(pacienteId: paciente.id!, produto: comSaldo,
      data: hoje, quantidade: 2));
    await tester.pumpWidget(MaterialApp(home: PacienteDetalhePage(paciente: paciente,
      agendamentosRepo: AgendamentosRepo(db), aplicacoesRepo: aplicacoes, produtosRepo: produtos)));
    await esperar(tester);
    expect(find.text('Lote L1 — 2 un.'), findsOneWidget);
  });
}
