import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/aplicacoes_repo.dart';
import 'package:clinica_app/data/produtos_repo.dart';
import 'package:clinica_app/domain/modelos.dart';
import 'package:clinica_app/domain/erros.dart';

void main() {
  late Database db;
  late AplicacoesRepo repo;
  late ProdutosRepo produtos;
  late int paciente;
  final hoje = DateTime(2026, 11, 27);
  setUpAll(() { sqfliteFfiInit(); databaseFactory = databaseFactoryFfi; });
  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    repo = AplicacoesRepo(db, agora: () => hoje);
    produtos = ProdutosRepo(db);
    paciente = await db.insert('pacientes', {'nome': 'Ana', 'criado_em': '2026-11-27'});
  });
  tearDown(() async => db.close());
  Future<Produto> produto(int saldo) async {
    final p = Produto(nome: 'X', lote: 'L1', validade: '2027-01-01',
      precoCentavos: 100, criadoEm: '2026-11-27', quantidadeEmEstoque: saldo);
    final id = await produtos.criar(p);
    return (await produtos.buscarPorId(id))!;
  }
  Future<int> vincular(Produto p, int quantidade, {int? pacienteId}) => repo.criar(
    pacienteId: pacienteId ?? paciente, produto: p, data: hoje, quantidade: quantidade);
  test('vincular com quantidade 2 grava a aplicação e desconta 2 do saldo', () async {
    final p = await produto(5);
    await vincular(p, 2);
    expect((await db.query('aplicacoes')).single['quantidade'], 2);
    expect((await produtos.buscarPorId(p.id!))!.quantidadeEmEstoque, 3);
    expect((await repo.listarPorPaciente(paciente)).single.quantidade, 2);
  });
  test('vincular acima do saldo lança EstoqueInsuficienteError e não grava nada', () async {
    final p = await produto(2);
    await expectLater(vincular(p, 3), throwsA(isA<EstoqueInsuficienteError>()));
    expect(await db.query('aplicacoes'), isEmpty);
    expect((await produtos.buscarPorId(p.id!))!.quantidadeEmEstoque, 2);
  });
  test('produto com saldo velho em memória é relido do banco', () async {
    final p = await produto(99);
    await db.update('produtos', {'quantidade_em_estoque': 2}, where: 'id = ?', whereArgs: [p.id]);
    await expectLater(vincular(p, 3), throwsA(isA<EstoqueInsuficienteError>()));
    expect(await db.query('aplicacoes'), isEmpty);
    expect((await produtos.buscarPorId(p.id!))!.quantidadeEmEstoque, 2);
  });
  test('duas baixas concorrentes de 1 com saldo 1 não deixam saldo negativo', () async {
    final p = await produto(1);
    Future<Object> tentativa() async {
      try { return await vincular(p, 1); } on EstoqueInsuficienteError catch (e) { return e; }
    }
    final resultados = await Future.wait([tentativa(), tentativa()]);
    expect(resultados.whereType<int>(), hasLength(1));
    expect(resultados.whereType<EstoqueInsuficienteError>(), hasLength(1));
    expect((await produtos.buscarPorId(p.id!))!.quantidadeEmEstoque, 0);
    expect(await db.query('aplicacoes'), hasLength(1));
  });
  test('CHECK recusa saldo negativo no produto', () async {
    await expectLater(produto(-1), throwsA(isA<DatabaseException>()));
  });
  test('CHECK recusa quantidade 0 na aplicação', () async {
    final p = await produto(1);
    await expectLater(db.insert('aplicacoes', {'paciente_id': paciente, 'produto_id': p.id,
      'data': '2026-11-27', 'criado_em': '2026-11-27', 'quantidade': 0}), throwsA(isA<DatabaseException>()));
  });
  test('UPDATE sem linha afetada recusa e não insere aplicação', () async {
    final p = await produto(1);
    await db.execute('''CREATE TRIGGER ignorar_baixa BEFORE UPDATE ON produtos
      BEGIN SELECT RAISE(IGNORE); END''');
    await expectLater(vincular(p, 1), throwsA(isA<EstoqueInsuficienteError>()
      .having((e) => e.toString(), 'mensagem', 'Estoque insuficiente: resta 1 unidade.')));
    expect(await db.query('aplicacoes'), isEmpty);
    expect((await produtos.buscarPorId(p.id!))!.quantidadeEmEstoque, 1);
  });
  test('quantidade zero é recusada sem alterar saldo', () async {
    final p = await produto(3);
    await expectLater(vincular(p, 0), throwsA(isA<EstoqueInsuficienteError>()
      .having((e) => e.mensagem, 'mensagem', 'A quantidade deve ser pelo menos 1.')));
    expect(await db.query('aplicacoes'), isEmpty);
    expect((await produtos.buscarPorId(p.id!))!.quantidadeEmEstoque, 3);
  });
  test('falha na inserção reverte a baixa', () async {
    final p = await produto(3);
    await expectLater(vincular(p, 2, pacienteId: 999), throwsA(isA<DatabaseException>()));
    expect((await produtos.buscarPorId(p.id!))!.quantidadeEmEstoque, 3);
    expect(await db.query('aplicacoes'), isEmpty);
  });
}
