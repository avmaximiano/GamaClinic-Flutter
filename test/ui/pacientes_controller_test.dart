import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/pacientes_repo.dart';
import 'package:clinica_app/domain/modelos.dart';
import 'package:clinica_app/ui/pacientes/pacientes_controller.dart';

void main() {
  const agora = '2026-11-26T10:00:00';
  late Database db;
  late PacientesRepo repo;
  late PacientesController controller;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    repo = PacientesRepo(db);
    controller = PacientesController(repo);
  });

  tearDown(() async => db.close());

  test('salvar com nome em branco devolve mensagem e não grava', () async {
    final erro = await controller.salvar(
      const Paciente(nome: '  ', criadoEm: agora),
    );

    expect(erro, 'Informe o nome do paciente.');
    expect(controller.lista, isEmpty);
    expect(await repo.listar(), isEmpty);
  });

  test('salvar nome válido cria e recarrega a lista', () async {
    final erro = await controller.salvar(
      const Paciente(nome: 'Ana Carla', criadoEm: agora),
    );

    expect(erro, isNull);
    expect(controller.lista.single.nome, 'Ana Carla');
  });

  test('salvar com id existente atualiza em vez de duplicar', () async {
    await controller.salvar(const Paciente(nome: 'Ana', criadoEm: agora));
    final existente = controller.lista.single;

    await controller.salvar(
      Paciente(id: existente.id, nome: 'Ana Carla', criadoEm: agora),
    );

    expect(controller.lista.single.nome, 'Ana Carla');
    expect(controller.lista.length, 1);
  });

  test('busca em branco lista todos e busca preenchida filtra', () async {
    await controller.salvar(const Paciente(nome: 'Ana Carla', criadoEm: agora));
    await controller.salvar(const Paciente(nome: 'Bruno', criadoEm: agora));

    await controller.definirBusca('   ');
    expect(controller.lista.length, 2);

    await controller.definirBusca('bruno');
    expect(controller.lista.single.nome, 'Bruno');

    await controller.definirBusca('inexistente');
    expect(controller.lista, isEmpty);
  });

  test('excluir paciente com histórico devolve a mensagem de recusa', () async {
    await controller.salvar(const Paciente(nome: 'Ana', criadoEm: agora));
    final ana = controller.lista.single;
    await db.insert('agendamentos', {
      'paciente_id': ana.id,
      'data_hora': '2026-11-27T09:00',
      'criado_em': agora,
    });

    final erro = await controller.excluir(ana.id!);

    expect(erro, contains('agendamento ou aplicação'));
    expect(controller.lista.length, 1);
  });

  test('excluir paciente sem histórico remove da lista', () async {
    await controller.salvar(const Paciente(nome: 'Ana', criadoEm: agora));
    final ana = controller.lista.single;

    final erro = await controller.excluir(ana.id!);

    expect(erro, isNull);
    expect(controller.lista, isEmpty);
  });
}
