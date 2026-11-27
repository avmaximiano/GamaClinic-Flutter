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
import 'package:clinica_app/ui/pacientes/pacientes_controller.dart';
import 'package:clinica_app/ui/produtos/produtos_controller.dart';
import 'package:clinica_app/ui/produtos/produtos_page.dart';

void main() {
  final hoje = DateTime(2026, 11, 26, 23, 59);
  late Database db;
  late ProdutosRepo repo;
  late ProdutosController controller;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    repo = ProdutosRepo(db, agora: () => hoje);
    controller = ProdutosController(repo, agora: () => hoje);
  });
  tearDown(() async {
    controller.dispose();
    await db.close();
  });

  Widget app() => MaterialApp(
    locale: const Locale('pt', 'BR'),
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('pt', 'BR')],
    home: ProdutosPage(controller: controller),
  );

  Future<void> esperar(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('lista marca produto vencido e não marca o que vence hoje', (tester) async {
    await tester.runAsync(() async {
      for (final entrada in {'Ontem': '2026-11-25', 'Hoje': '2026-11-26',
        'Futuro': '2027-01-01'}.entries) {
        await repo.criar(Produto(nome: entrada.key, lote: 'L1',
          validade: entrada.value, precoCentavos: 123456,
          criadoEm: hoje.toIso8601String()));
      }
    });
    await tester.pumpWidget(app());
    await esperar(tester);
    expect(find.text('VENCIDO'), findsOneWidget);
    final chip = tester.widget<Chip>(find.byType(Chip));
    expect(chip.backgroundColor, Colors.red.shade100);
    expect((chip.label as Text).style!.color, Colors.red.shade900);
    final vencido = find.ancestor(of: find.text('Ontem'), matching: find.byType(ListTile));
    final hojeTile = find.ancestor(of: find.text('Hoje'), matching: find.byType(ListTile));
    expect(find.descendant(of: vencido, matching: find.text('VENCIDO')), findsOneWidget);
    expect(find.descendant(of: hojeTile, matching: find.text('VENCIDO')), findsNothing);
    expect(find.textContaining('25/11/2026'), findsOneWidget);
    expect(find.textContaining('26/11/2026'), findsOneWidget);
    expect(find.textContaining('01/01/2027'), findsOneWidget);
    expect(find.textContaining('R\$ 1.234,56'), findsNWidgets(3));
  });

  testWidgets('tocar no produto abre o formulário preenchido', (tester) async {
    late Produto original;
    await tester.runAsync(() async {
      await repo.criar(const Produto(nome: 'Produto Teste', lote: 'L-123',
          validade: '2027-01-01', precoCentavos: 123456,
          criadoEm: '2026-01-01T10:00:00'));
      original = (await repo.listar()).single;
    });
    await tester.pumpWidget(app());
    await esperar(tester);
    await tester.tap(find.text('Produto Teste'));
    await esperar(tester);
    expect(find.text('Editar produto'), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(const Key('campo-nome')))
        .controller!.text, original.nome);
    expect(tester.widget<TextField>(find.byKey(const Key('campo-lote')))
        .controller!.text, original.lote);
    expect(find.text('01/01/2027'), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(const Key('campo-preco')))
        .controller!.text, '1.234,56');
    await tester.enterText(find.byKey(const Key('campo-quantidade-estoque')), '9');
    // Salvar sem mexer no preço deve aceitar o valor formatado.
    await tester.enterText(find.byKey(const Key('campo-lote')), 'L-corrigido');
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await esperar(tester);
    await esperar(tester);
    expect(find.text('Editar produto'), findsNothing);
    var salvos = (await tester.runAsync(() => repo.listar()))!;
    expect(salvos, hasLength(1));
    expect(salvos.single.id, original.id);
    expect(salvos.single.criadoEm, original.criadoEm);
    expect(salvos.single.lote, 'L-corrigido');
    expect(salvos.single.precoCentavos, 123456);
    await tester.tap(find.text('Produto Teste'));
    await esperar(tester);
    await tester.enterText(find.byKey(const Key('campo-preco')), '25,90');
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await esperar(tester);
    await esperar(tester);
    expect(find.text('Editar produto'), findsNothing);
    salvos = (await tester.runAsync(() => repo.listar()))!;
    expect(salvos, hasLength(1));
    expect(salvos.single.precoCentavos, 2590);
    expect(salvos.single.quantidadeEmEstoque, 9);
    expect(find.textContaining('R\$ 25,90'), findsOneWidget);
  });

  testWidgets('excluir com confirmação remove da lista', (tester) async {
    await tester.runAsync(() => repo.criar(const Produto(nome: 'Por engano',
        lote: 'L1', validade: '2027-01-01', precoCentavos: 1000,
        criadoEm: '2026-01-01T10:00:00')));
    await tester.pumpWidget(app());
    await esperar(tester);
    await tester.tap(find.byTooltip('Excluir'));
    await esperar(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Excluir Por engano?'), findsOneWidget);
    expect((await tester.runAsync(() => repo.listar()))!, hasLength(1));
    await tester.tap(find.text('Cancelar'));
    await esperar(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Por engano'), findsOneWidget);
    await tester.tap(find.byTooltip('Excluir'));
    await esperar(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await esperar(tester);
    await esperar(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Por engano'), findsNothing);
    expect(find.text('Nenhum produto cadastrado.'), findsOneWidget);
    expect(await tester.runAsync(() => repo.listar()), isEmpty);
  });

  testWidgets('exclusão bloqueada mostra a mensagem em SnackBar', (tester) async {
    late int id;
    await tester.runAsync(() async {
      id = await repo.criar(const Produto(nome: 'Aplicado', lote: 'L1',
          validade: '2027-01-01', precoCentavos: 1000,
          criadoEm: '2026-01-01T10:00:00'));
      final pacienteId = await db.insert('pacientes', {
        'nome': 'Ana', 'criado_em': hoje.toIso8601String(),
      });
      await db.insert('aplicacoes', {
        'paciente_id': pacienteId, 'produto_id': id, 'data': '2026-11-26',
        'criado_em': hoje.toIso8601String(),
      });
    });
    await tester.pumpWidget(app());
    await esperar(tester);
    await tester.tap(find.byTooltip('Excluir'));
    await esperar(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await esperar(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.descendant(of: find.byType(SnackBar), matching: find.text(
        'Produto já foi aplicado em paciente e não pode ser excluído.')), findsOneWidget);
    expect(find.text('Aplicado'), findsOneWidget);
    expect((await tester.runAsync(() => repo.listar()))!.single.id, id);
    expect(tester.takeException(), isNull);
  });

  testWidgets('estado vazio e cadastro por formulário com validade e preço', (tester) async {
    await tester.pumpWidget(app());
    await esperar(tester);
    expect(find.text('Nenhum produto cadastrado.'), findsOneWidget);
    await tester.tap(find.text('Novo produto'));
    await esperar(tester);
    await tester.enterText(find.byKey(const Key('campo-nome')), 'Produto Teste');
    await tester.enterText(find.byKey(const Key('campo-lote')), 'L-123');
    await tester.tap(find.byKey(const Key('campo-validade')));
    await esperar(tester);
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await esperar(tester);
    expect(find.text('26/11/2026'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('campo-preco')), '1.234,56');
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await esperar(tester);
    await esperar(tester);
    expect(find.text('Salvar'), findsNothing);
    expect(find.text('Produto Teste'), findsOneWidget);
    expect(find.text('VENCIDO'), findsNothing);
    final salvos = await tester.runAsync(() => repo.listar());
    expect(salvos!.single.precoCentavos, 123456);
    expect(salvos.single.validade, '2026-11-26');
    expect(salvos.single.lote, 'L-123');
  });

  testWidgets('formulário exibe mensagens do domínio e não grava inválidos', (tester) async {
    await tester.pumpWidget(app());
    await esperar(tester);
    await tester.tap(find.text('Novo produto'));
    await esperar(tester);
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await esperar(tester);
    expect(find.text('Informe o nome do produto.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('campo-nome')), 'Produto');
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await esperar(tester);
    expect(find.text('Informe o lote.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('campo-lote')), 'L1');
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await esperar(tester);
    expect(find.text('Data de validade inválida.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('campo-validade')));
    await esperar(tester);
    await tester.tap(find.text('OK'));
    await esperar(tester);
    await tester.enterText(find.byKey(const Key('campo-preco')), '12.5');
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await esperar(tester);
    expect(find.text('Informe o preço.'), findsOneWidget);
    final salvos = await tester.runAsync(() => repo.listar());
    expect(salvos, isEmpty);
  });

  testWidgets('máscara leve limita caracteres e não reinterpreta ponto decimal', (tester) async {
    await tester.pumpWidget(app());
    await esperar(tester);
    await tester.tap(find.text('Novo produto'));
    await esperar(tester);
    final campo = find.byKey(const Key('campo-preco'));
    await tester.enterText(campo, 'R\$ 1.234,56abc');
    expect(tester.widget<TextField>(campo).controller!.text, '1.234,56');
    await tester.enterText(campo, '12.5');
    expect(tester.widget<TextField>(campo).controller!.text, '12.5');
  });

  testWidgets('cancelar seletor de validade não escolhe uma data', (tester) async {
    await tester.pumpWidget(app());
    await esperar(tester);
    await tester.tap(find.text('Novo produto'));
    await esperar(tester);
    await tester.tap(find.byKey(const Key('campo-validade')));
    await esperar(tester);
    await tester.tap(find.text('Cancelar'));
    await esperar(tester);
    expect(find.text('Selecionar'), findsOneWidget);
    expect(find.text('26/11/2026'), findsNothing);
  });

  testWidgets('rota /produtos abre a lista real', (tester) async {
    final pacientes = PacientesRepo(db);
    final pc = PacientesController(pacientes);
    addTearDown(pc.dispose);
    final rotas = montarRotas(pacientesRepo: pacientes, pacientesController: pc,
      agendamentosRepo: AgendamentosRepo(db), aplicacoesRepo: AplicacoesRepo(db),
      produtosRepo: repo);
    expect(rotas, contains('/produtos'));
    await tester.pumpWidget(MaterialApp(routes: rotas, home: Builder(
      builder: (context) => Scaffold(body: TextButton(
        onPressed: () => Navigator.of(context).pushNamed('/produtos'),
        child: const Text('Abrir produtos'),
      )),
    )));
    await tester.tap(find.text('Abrir produtos'));
    await esperar(tester);
    expect(find.byType(ProdutosPage), findsOneWidget);
    expect(find.text('Tela em construção.'), findsNothing);
  });
}
