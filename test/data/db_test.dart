import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/db.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('abrirBanco cria as quatro tabelas na versão 2', () async {
    final db = await abrirBanco(caminho: inMemoryDatabasePath);
    expect(await db.getVersion(), 2);

    final nomes = (await db.query('sqlite_master', where: "type='table'"))
        .map((linha) => linha['name'])
        .toSet();

    expect(
      nomes.containsAll({'pacientes', 'produtos', 'agendamentos', 'aplicacoes'}),
      isTrue,
      reason: 'tabelas encontradas: $nomes',
    );
    await db.close();
  });

  test('migra arquivo v1 preservando dados e padrões de estoque', () async {
    final diretorio = await Directory.systemTemp.createTemp('clinica-migracao-');
    final caminho = '${diretorio.path}/v1.db';
    addTearDown(() => diretorio.delete(recursive: true));
    final antigo = await openDatabase(caminho, version: 1,
      onCreate: (db, _) async {
        await db.execute('CREATE TABLE pacientes (id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'nome TEXT NOT NULL, telefone TEXT, nascimento TEXT, observacoes TEXT, criado_em TEXT NOT NULL)');
        await db.execute('CREATE TABLE produtos (id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'nome TEXT NOT NULL, lote TEXT NOT NULL, validade TEXT NOT NULL, '
          'preco_centavos INTEGER NOT NULL CHECK (preco_centavos >= 0), criado_em TEXT NOT NULL)');
        await db.execute('CREATE TABLE agendamentos (id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'paciente_id INTEGER NOT NULL REFERENCES pacientes(id) ON DELETE RESTRICT, '
          'data_hora TEXT NOT NULL, observacoes TEXT, criado_em TEXT NOT NULL)');
        await db.execute('CREATE INDEX idx_agendamentos_data ON agendamentos(data_hora)');
        await db.execute('CREATE TABLE aplicacoes (id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'paciente_id INTEGER NOT NULL REFERENCES pacientes(id) ON DELETE RESTRICT, '
          'produto_id INTEGER NOT NULL REFERENCES produtos(id) ON DELETE RESTRICT, '
          'data TEXT NOT NULL, observacoes TEXT, criado_em TEXT NOT NULL)');
        await db.execute('CREATE INDEX idx_aplicacoes_paciente ON aplicacoes(paciente_id)');
      });
    await antigo.insert('pacientes', {'nome': 'Ana', 'criado_em': '2026-11-27'});
    final produto = {'nome': 'Antigo', 'lote': 'L1', 'validade': '2027-01-01',
      'preco_centavos': 100, 'criado_em': '2026-11-27'};
    await antigo.insert('produtos', produto);
    final aplicacao = {'paciente_id': 1, 'produto_id': 1,
      'data': '2026-11-27', 'criado_em': '2026-11-27'};
    await antigo.insert('aplicacoes', aplicacao);
    await antigo.close();
    final db = await abrirBanco(caminho: caminho);
    addTearDown(db.close);
    expect(await db.getVersion(), 2);
    expect((await db.rawQuery('PRAGMA table_info(produtos)')).map((c) => c['name']),
      contains('quantidade_em_estoque'));
    expect((await db.rawQuery('PRAGMA table_info(aplicacoes)')).map((c) => c['name']),
      contains('quantidade'));
    expect((await db.query('produtos')).single['quantidade_em_estoque'], 0);
    expect((await db.query('aplicacoes')).single['quantidade'], 1);
    await db.insert('produtos', {...produto, 'quantidade_em_estoque': 7});
    await db.insert('aplicacoes', {...aplicacao, 'quantidade': 2});
    expect(await db.query('produtos'), hasLength(2));
    expect(await db.query('aplicacoes'), hasLength(2));
    await expectLater(db.update('produtos', {'quantidade_em_estoque': -1}),
      throwsA(isA<DatabaseException>()));
    await expectLater(db.insert('aplicacoes', {...aplicacao, 'quantidade': 0}),
      throwsA(isA<DatabaseException>()));
  });

  test('produto recusa preço negativo pelo CHECK', () async {
    final db = await abrirBanco(caminho: inMemoryDatabasePath);
    await expectLater(
      db.insert('produtos', {
        'nome': 'X',
        'lote': 'L',
        'validade': '2027-01-01',
        'preco_centavos': -1,
        'criado_em': '2026-11-26T10:00:00',
      }),
      throwsA(isA<DatabaseException>()),
    );
    await db.close();
  });

  test('aplicação exige paciente existente (FK)', () async {
    final db = await abrirBanco(caminho: inMemoryDatabasePath);
    await expectLater(
      db.insert('aplicacoes', {
        'paciente_id': 999,
        'produto_id': 999,
        'data': '2026-11-26',
        'criado_em': '2026-11-26T10:00:00',
      }),
      throwsA(isA<DatabaseException>()),
    );
    await db.close();
  });
}
