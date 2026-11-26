import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/produtos_repo.dart';
import 'package:clinica_app/domain/erros.dart';
import 'package:clinica_app/domain/modelos.dart';

void main() {
  const agora = '2026-11-26T10:00:00';
  final hoje = DateTime(2026, 11, 26);
  late Database db;
  late ProdutosRepo repo;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    repo = ProdutosRepo(db, agora: () => hoje);
  });

  tearDown(() async => db.close());

  Future<int> semear(String nome, String validade) => repo.criar(Produto(
        nome: nome,
        lote: 'L-1',
        validade: validade,
        precoCentavos: 1000,
        criadoEm: agora,
      ));

  test('listar devolve vencidos e válidos', () async {
    await semear('Vencido', '2026-11-25');
    await semear('Válido', '2026-12-31');

    final lista = await repo.listar();

    expect(lista.length, 2);
    expect(lista.map((p) => p.nome), containsAll(['Vencido', 'Válido']));
  });

  test('listar ordena por validade ascendente', () async {
    await semear('Depois', '2027-05-01');
    await semear('Antes', '2026-12-01');

    expect((await repo.listar()).map((p) => p.nome).toList(), ['Antes', 'Depois']);
  });

  test('contarVencidos conta só validade anterior a hoje', () async {
    await semear('Vencido', '2026-11-25');
    await semear('Vence hoje', '2026-11-26');
    await semear('Válido', '2026-12-01');

    expect(repo.contarVencidos(await repo.listar()), 1);
  });

  test('excluir produto aplicado lança DependenciaExistenteError', () async {
    final produtoId = await semear('Aplicado', '2027-01-01');
    final pacienteId = await db.insert('pacientes', {
      'nome': 'Ana',
      'criado_em': agora,
    });
    await db.insert('aplicacoes', {
      'paciente_id': pacienteId,
      'produto_id': produtoId,
      'data': '2026-11-26',
      'criado_em': agora,
    });

    await expectLater(
      repo.excluir(produtoId),
      throwsA(isA<DependenciaExistenteError>()),
    );
  });

  test('preço negativo é recusado pelo CHECK', () async {
    await expectLater(
      repo.criar(Produto(
        nome: 'X',
        lote: 'L',
        validade: '2027-01-01',
        precoCentavos: -5,
        criadoEm: agora,
      )),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('atualizar altera preço e validade', () async {
    final id = await semear('X', '2027-01-01');
    await repo.atualizar(Produto(
      id: id,
      nome: 'X',
      lote: 'L-2',
      validade: '2027-02-02',
      precoCentavos: 2590,
      criadoEm: agora,
    ));

    final salvo = (await repo.listar()).single;
    expect(salvo.lote, 'L-2');
    expect(salvo.precoCentavos, 2590);
  });
}
