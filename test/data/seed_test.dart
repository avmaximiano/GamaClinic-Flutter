import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/produtos_repo.dart';
import 'package:clinica_app/data/seed.dart';
import 'package:clinica_app/domain/regras.dart';

void main() {
  final instante = DateTime(2026, 11, 26, 23, 45);
  const tabelas = ['pacientes', 'produtos', 'agendamentos', 'aplicacoes'];
  late Database db;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
  });

  tearDown(() async => db.close());

  Future<List<List<Map<String, Object?>>>> retrato() async => [
        for (final tabela in tabelas) await db.query(tabela, orderBy: 'id'),
      ];

  test(
      'semearDemo cria 5 pacientes, 6 produtos com 2 vencidos, 3 agendamentos e 2 aplicações',
      () async {
    await semearDemo(db, agora: () => instante);

    final dados = await retrato();
    expect(dados.map((linhas) => linhas.length), [5, 6, 3, 2]);
    expect(dados[0].map((p) => p['nome']), [
      'Ana Exemplo Souza',
      'Bruno Teste Lima',
      'Carla Demonstração Alves',
      'Diego Fictício Rocha',
      'Elisa Amostra Dias',
    ]);
    expect(dados[0].any((p) => p['telefone'] != null), isTrue);
    expect(dados[0].any((p) => p['telefone'] == null), isTrue);
    expect(dados[0].any((p) => p['nascimento'] != null), isTrue);
    expect(dados[0].any((p) => p['nascimento'] == null), isTrue);

    final repo = ProdutosRepo(db, agora: () => instante);
    final produtos = await repo.listar();
    expect(repo.contarVencidos(produtos), 2);
    expect(dados[1].map((p) => p['nome']), [
      'Toxina Botulínica 100U',
      'Ácido Hialurônico 1ml',
      'Colágeno 5ml',
      'Vitamina C 10ml',
      'Anestésico Tópico 30g',
      'Soro Fisiológico 500ml',
    ]);
    expect(dados[1].map((p) => p['lote']), [
      'L-1001', 'L-1002', 'L-1003', 'L-1004', 'L-1005', 'L-1006',
    ]);
    const validades = [
      '2027-05-25', '2027-02-24', '2027-12-31',
      '2026-11-26', '2026-10-27', '2026-07-29',
    ];
    expect(dados[1].map((p) => p['validade']), validades);
    expect(dados[1].map((p) => p['quantidade_em_estoque']), [8, 7, 12, 5, 6, 20]);
    expect(dados[3].map((a) => a['quantidade']), [2, 1]);
    for (var i = 0; i < dados[1].length; i++) {
      expect(produtoVencido(validades[i], instante), i >= 4);
      expect(dados[1][i]['preco_centavos'], isA<int>());
      expect(dados[1][i]['preco_centavos'] as int, greaterThanOrEqualTo(0));
    }
    expect(dados[2].map((a) => a['paciente_id']), [
      dados[0][0]['id'], dados[0][1]['id'], dados[0][2]['id'],
    ]);
    expect(dados[2].map((a) => a['data_hora']), [
      '2026-11-26T14:00', '2026-11-27T09:00', '2026-11-29T10:30',
    ]);
    expect(dados[3].map((a) => a['paciente_id']), [
      dados[0][0]['id'], dados[0][1]['id'],
    ]);
    expect(dados[3].map((a) => a['produto_id']), [
      dados[1][0]['id'], dados[1][1]['id'],
    ]);
    expect(dados[3].map((a) => a['data']), ['2026-11-19', '2026-11-23']);
    expect(dados[3].every((a) => (a['observacoes'] as String).isNotEmpty), isTrue);
    for (final linhas in dados) {
      for (final linha in linhas) {
        expect(DateTime.parse(linha['criado_em'] as String).year, 2026);
        expect((linha['criado_em'] as String).startsWith('2026-11-26'), isTrue);
      }
    }
  });

  test('semearDemo duas vezes não duplica', () async {
    await semearDemo(db, agora: () => instante);
    final antes = await retrato();

    await semearDemo(db, agora: () => instante.add(const Duration(days: 1)));

    final depois = await retrato();
    expect(depois.map((linhas) => linhas.length), [5, 6, 3, 2]);
    expect(depois, antes);
  });

  test('semearDemo não escreve em banco que já tem paciente', () async {
    await db.insert('pacientes', {
      'nome': 'Paciente Exemplo Existente',
      'criado_em': '2026-11-25',
    });
    final antes = await retrato();

    await semearDemo(db, agora: () => instante);

    final depois = await retrato();
    expect(depois.map((linhas) => linhas.length), [1, 0, 0, 0]);
    expect(depois, antes);
  });

  test('semearDemo reverte tudo se uma aplicação falhar e permite tentar de novo',
      () async {
    await db.execute('''
      CREATE TRIGGER recusar_segunda_aplicacao BEFORE INSERT ON aplicacoes
      WHEN (SELECT COUNT(*) FROM aplicacoes) = 1
      BEGIN
        SELECT RAISE(ABORT, 'Falha de teste');
      END
    ''');

    await expectLater(
      semearDemo(db, agora: () => instante),
      throwsA(isA<DatabaseException>()),
    );
    expect((await retrato()).map((linhas) => linhas.length), [0, 0, 0, 0]);

    await db.execute('DROP TRIGGER recusar_segunda_aplicacao');
    await semearDemo(db, agora: () => instante);
    expect((await retrato()).map((linhas) => linhas.length), [5, 6, 3, 2]);
  });
}
