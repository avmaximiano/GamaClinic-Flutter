import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/agendamentos_repo.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/domain/erros.dart';
import 'package:clinica_app/domain/modelos.dart';

void main() {
  const agora = '2026-11-26T10:00:00';
  final hoje = DateTime(2026, 11, 26);
  late Database db;
  late AgendamentosRepo repo;
  late int ana;
  late int bruno;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    repo = AgendamentosRepo(db, agora: () => hoje);
    ana = await db.insert('pacientes', {'nome': 'Ana', 'criado_em': agora});
    bruno = await db.insert('pacientes', {'nome': 'Bruno', 'criado_em': agora});
  });

  tearDown(() async => db.close());

  test('criar recusa horário duplicado do mesmo paciente', () async {
    await repo.criar(Agendamento(
      pacienteId: ana,
      dataHora: '2026-11-27T09:00',
      criadoEm: agora,
    ));

    await expectLater(
      repo.criar(Agendamento(
        pacienteId: ana,
        dataHora: '2026-11-27T09:00',
        criadoEm: agora,
      )),
      throwsA(isA<ConflitoHorarioError>()),
    );
  });

  test('mesmo horário para pacientes diferentes é permitido', () async {
    await repo.criar(Agendamento(
      pacienteId: ana,
      dataHora: '2026-11-27T09:00',
      criadoEm: agora,
    ));
    await repo.criar(Agendamento(
      pacienteId: bruno,
      dataHora: '2026-11-27T09:00',
      criadoEm: agora,
    ));

    expect((await repo.listarPorData(DateTime(2026, 11, 27))).length, 2);
  });

  test('listarPorData filtra pelo dia', () async {
    await repo.criar(Agendamento(
      pacienteId: ana,
      dataHora: '2026-11-27T09:00',
      criadoEm: agora,
    ));
    await repo.criar(Agendamento(
      pacienteId: ana,
      dataHora: '2026-11-28T10:00',
      criadoEm: agora,
    ));

    final doDia = await repo.listarPorData(DateTime(2026, 11, 27));
    expect(doDia.length, 1);
    expect(doDia.single.dataHora, '2026-11-27T09:00');
  });

  test('listarProximos começa hoje e vem ordenado', () async {
    await repo.criar(Agendamento(
      pacienteId: ana,
      dataHora: '2026-11-28T08:00',
      criadoEm: agora,
    ));
    await repo.criar(Agendamento(
      pacienteId: ana,
      dataHora: '2026-11-26T15:00',
      criadoEm: agora,
    ));

    final proximos = await repo.listarProximos();
    expect(proximos.map((a) => a.dataHora).toList(),
        ['2026-11-26T15:00', '2026-11-28T08:00']);
  });

  test('horarioOcupado responde por paciente e horário', () async {
    await repo.criar(Agendamento(
      pacienteId: ana,
      dataHora: '2026-11-27T09:00',
      criadoEm: agora,
    ));

    expect(await repo.horarioOcupado(ana, DateTime(2026, 11, 27, 9)), isTrue);
    expect(await repo.horarioOcupado(bruno, DateTime(2026, 11, 27, 9)), isFalse);
    expect(await repo.horarioOcupado(ana, DateTime(2026, 11, 27, 10)), isFalse);
  });

  test('excluir remove o agendamento', () async {
    final id = await repo.criar(Agendamento(
      pacienteId: ana,
      dataHora: '2026-11-27T09:00',
      criadoEm: agora,
    ));

    await repo.excluir(id);
    expect(await repo.listarPorData(DateTime(2026, 11, 27)), isEmpty);
  });
}
