import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/db.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('abrirBanco cria as quatro tabelas na versão 1', () async {
    final db = await abrirBanco(caminho: inMemoryDatabasePath);
    expect(await db.getVersion(), 1);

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
