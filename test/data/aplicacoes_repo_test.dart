import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/aplicacoes_repo.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/produtos_repo.dart';
import 'package:clinica_app/domain/erros.dart';
import 'package:clinica_app/domain/modelos.dart';

void main() {
  const agora = '2026-11-26T10:00:00';
  final hoje = DateTime(2026, 11, 26);
  late Database db;
  late AplicacoesRepo repo;
  late ProdutosRepo produtos;
  late int ana;
  late int bruno;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    repo = AplicacoesRepo(db, agora: () => hoje);
    produtos = ProdutosRepo(db, agora: () => hoje);
    ana = await db.insert('pacientes', {'nome': 'Ana', 'criado_em': agora});
    bruno = await db.insert('pacientes', {'nome': 'Bruno', 'criado_em': agora});
  });

  tearDown(() async => db.close());

  Future<Produto> criarProduto(String validade) async {
    final id = await produtos.criar(Produto(
      nome: 'Ácido',
      quantidadeEmEstoque: 10,
      lote: 'L-1',
      validade: validade,
      precoCentavos: 15000,
      criadoEm: agora,
    ));
    return (await produtos.buscarPorId(id))!;
  }

  test('criar recusa produto vencido mesmo chamado direto', () async {
    final vencido = await criarProduto('2026-11-25');

    await expectLater(
      repo.criar(quantidade: 1, pacienteId: ana, produto: vencido, data: hoje),
      throwsA(isA<ProdutoVencidoError>()),
    );
  });

  test('criar recusa data futura', () async {
    final valido = await criarProduto('2027-01-01');

    await expectLater(
      repo.criar(
        quantidade: 1,
        pacienteId: ana,
        produto: valido,
        data: DateTime(2026, 11, 27),
      ),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('criar aceita produto que vence hoje', () async {
    final venceHoje = await criarProduto('2026-11-26');

    final id = await repo.criar(
      quantidade: 1,
      pacienteId: ana,
      produto: venceHoje,
      data: hoje,
    );

    expect(id, greaterThan(0));
  });

  test('listarPorPaciente devolve só as do paciente', () async {
    final produto = await criarProduto('2027-01-01');
    await repo.criar(quantidade: 1, pacienteId: ana, produto: produto, data: hoje);
    await repo.criar(quantidade: 1, pacienteId: bruno, produto: produto, data: hoje);

    final daAna = await repo.listarPorPaciente(ana);
    expect(daAna.length, 1);
    expect(daAna.single.pacienteId, ana);
    expect(daAna.single.produtoId, produto.id);
  });

  test('excluir produto aplicado lança DependenciaExistenteError', () async {
    final produto = await criarProduto('2027-01-01');
    await repo.criar(quantidade: 1, pacienteId: ana, produto: produto, data: hoje);

    await expectLater(
      produtos.excluir(produto.id!),
      throwsA(isA<DependenciaExistenteError>()),
    );
  });

  test('observação é persistida', () async {
    final produto = await criarProduto('2027-01-01');
    await repo.criar(
      quantidade: 1,
      pacienteId: ana,
      produto: produto,
      data: hoje,
      observacoes: 'aplicado na região A',
    );

    final salva = (await repo.listarPorPaciente(ana)).single;
    expect(salva.observacoes, 'aplicado na região A');
  });
}
