import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/domain/modelos.dart';
import 'package:clinica_app/data/produtos_repo.dart';
import 'package:clinica_app/ui/produtos/produtos_controller.dart';

void main() {
  final hoje = DateTime(2026, 11, 26, 15);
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

  test('salvar com produto existente atualiza em vez de criar', () async {
    await repo.criar(const Produto(nome: 'Original', lote: 'L1',
        validade: '2027-01-01', precoCentavos: 1000,
        criadoEm: '2026-01-01T10:00:00'));
    final existente = (await repo.listar()).single;
    expect(await controller.salvar(quantidadeTexto: '1', existente: existente, nome: 'Corrigido',
        lote: 'L2', validade: '2027-02-02', precoTexto: '1.234,56'), isNull);
    final salvos = await repo.listar();
    expect(salvos, hasLength(1));
    expect(salvos.single.nome, 'Corrigido');
    expect(salvos.single.lote, 'L2');
    expect(salvos.single.validade, '2027-02-02');
    expect(salvos.single.precoCentavos, 123456);
    expect(controller.lista.single.toMap(), salvos.single.toMap());
  });

  test('editar mantém id e criadoEm originais', () async {
    await repo.criar(const Produto(nome: 'Original', lote: 'L1',
        validade: '2027-01-01', precoCentavos: 1000,
        criadoEm: '2026-01-01T10:00:00'));
    final existente = (await repo.listar()).single;
    expect(await controller.salvar(quantidadeTexto: '1', existente: existente, nome: 'Editado',
        lote: 'L2', validade: '2027-01-01', precoTexto: '25,90'), isNull);
    final salvo = (await repo.listar()).single;
    expect(salvo.id, existente.id);
    expect(salvo.criadoEm, existente.criadoEm);
    expect(salvo.precoCentavos, 2590);
  });

  test('excluir produto aplicado devolve a mensagem de dependência', () async {
    final id = await repo.criar(const Produto(nome: 'Aplicado', lote: 'L1',
        validade: '2027-01-01', precoCentavos: 1000,
        criadoEm: '2026-01-01T10:00:00'));
    final pacienteId = await db.insert('pacientes', {
      'nome': 'Ana', 'criado_em': hoje.toIso8601String(),
    });
    await db.insert('aplicacoes', {
      'paciente_id': pacienteId, 'produto_id': id, 'data': '2026-11-26',
      'criado_em': hoje.toIso8601String(),
    });
    await controller.carregar();
    expect(await controller.excluir(id),
        'Produto já foi aplicado em paciente e não pode ser excluído.');
    expect((await repo.listar()).single.id, id);
    expect(controller.lista.single.id, id);
  });

  test('excluir propaga erros inesperados do repositório', () async {
    // Tabela ausente provoca um erro real de banco, não uma dependência.
    await db.execute('DROP TABLE aplicacoes');
    await db.execute('DROP TABLE produtos');
    await expectLater(controller.excluir(1), throwsA(isA<DatabaseException>()));
  });

  test('carregar pendente não notifica depois de dispose', () async {
    final descartado = ProdutosController(repo, agora: () => hoje);
    final carregamento = descartado.carregar();
    descartado.dispose();
    await expectLater(carregamento, completes);
  });

  test('salvar com preço inválido devolve "Informe o preço." e não grava', () async {
    for (final preco in ['', 'abc', '12.5', '-3,00']) {
      expect(await controller.salvar(quantidadeTexto: '1', nome: 'Produto Teste', lote: 'L1',
          validade: '2027-01-01', precoTexto: preco), 'Informe o preço.');
    }
    expect(await repo.listar(), isEmpty);
    expect(controller.lista, isEmpty);
  });

  test('salvar converte "1.234,56" em 123456 centavos', () async {
    expect(await controller.salvar(quantidadeTexto: '1', nome: 'Produto Teste', lote: 'L1',
        validade: '2027-01-01', precoTexto: '1.234,56'), isNull);
    expect((await repo.listar()).single.precoCentavos, 123456);
    expect(controller.lista.single.precoCentavos, 123456);
    expect(controller.lista.single.criadoEm, hoje.toIso8601String());
  });

  test('salvar devolve as mensagens de nome, lote e validade do domínio', () async {
    expect(await controller.salvar(quantidadeTexto: '1', nome: ' ', lote: 'L1', validade: '2027-01-01',
        precoTexto: '10'), 'Informe o nome do produto.');
    expect(await controller.salvar(quantidadeTexto: '1', nome: 'X', lote: ' ', validade: '2027-01-01',
        precoTexto: '10'), 'Informe o lote.');
    expect(await controller.salvar(quantidadeTexto: '1', nome: 'X', lote: 'L1', validade: '2027-02-30',
        precoTexto: '10'), 'Data de validade inválida.');
    expect(await repo.listar(), isEmpty);
  });

  test('carregar ordena por validade e identifica vencidos por data local', () async {
    for (final validade in ['2026-11-27', '2026-11-25', '2026-11-26']) {
      expect(await controller.salvar(quantidadeTexto: '1', nome: 'Produto $validade', lote: 'L1',
          validade: validade, precoTexto: '0,99'), isNull);
    }
    await controller.carregar();
    expect(controller.lista.map((p) => p.validade).toList(),
        ['2026-11-25', '2026-11-26', '2026-11-27']);
    expect(controller.vencido(controller.lista[0]), isTrue);
    expect(controller.vencido(controller.lista[1]), isFalse);
    expect(controller.vencido(controller.lista[2]), isFalse);
  });
}
