import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/pacientes_repo.dart';
import 'package:clinica_app/domain/erros.dart';
import 'package:clinica_app/domain/modelos.dart';

void main() {
  const agora = '2026-11-26T10:00:00';
  late Database db;
  late PacientesRepo repo;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    repo = PacientesRepo(db);
  });

  tearDown(() async => db.close());

  test('criar e listar devolve o paciente salvo', () async {
    final id = await repo.criar(Paciente(nome: 'Ana Carla', criadoEm: agora));
    final lista = await repo.listar();

    expect(id, greaterThan(0));
    expect(lista.single.id, id);
    expect(lista.single.nome, 'Ana Carla');
  });

  test('busca ignora caixa', () async {
    await repo.criar(Paciente(nome: 'Ana Carla Rosolem', criadoEm: agora));

    expect((await repo.listar(busca: 'ana carla')).length, 1);
    expect((await repo.listar(busca: 'ROSOLEM')).length, 1);
  });

  test('busca ignora acentos', () async {
    await repo.criar(Paciente(nome: 'José Ângelo', criadoEm: agora));

    expect((await repo.listar(busca: 'jose angelo')).length, 1);
  });

  test('busca em branco devolve todos', () async {
    await repo.criar(Paciente(nome: 'Ana', criadoEm: agora));
    await repo.criar(Paciente(nome: 'Bruno', criadoEm: agora));

    expect((await repo.listar(busca: '   ')).length, 2);
  });

  test('lista vem ordenada por nome', () async {
    await repo.criar(Paciente(nome: 'Zeca', criadoEm: agora));
    await repo.criar(Paciente(nome: 'ana', criadoEm: agora));

    expect((await repo.listar()).map((p) => p.nome).toList(), ['ana', 'Zeca']);
  });

  test('atualizar altera o nome', () async {
    final id = await repo.criar(Paciente(nome: 'Ana', criadoEm: agora));
    await repo.atualizar(Paciente(id: id, nome: 'Ana Carla', criadoEm: agora));

    expect((await repo.listar()).single.nome, 'Ana Carla');
  });

  test('excluir paciente com agendamento lança DependenciaExistenteError', () async {
    final id = await repo.criar(Paciente(nome: 'Ana', criadoEm: agora));
    await db.insert('agendamentos', {
      'paciente_id': id,
      'data_hora': '2026-11-27T09:00',
      'criado_em': agora,
    });

    await expectLater(
      repo.excluir(id),
      throwsA(isA<DependenciaExistenteError>()),
    );
  });

  test('excluir paciente sem histórico remove', () async {
    final id = await repo.criar(Paciente(nome: 'Ana', criadoEm: agora));
    await repo.excluir(id);

    expect(await repo.listar(), isEmpty);
  });
}
