import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/agendamentos_repo.dart';
import 'package:clinica_app/data/pacientes_repo.dart';
import 'package:clinica_app/domain/modelos.dart';
import 'package:clinica_app/ui/agendamentos/agendamentos_controller.dart';

void main() {
  final hoje = DateTime(2026, 11, 26, 15);
  late Database db;
  late AgendamentosRepo repo;
  late AgendamentosController controller;
  late int pacienteId;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    final pacientes = PacientesRepo(db);
    pacienteId = await pacientes.criar(
      Paciente(nome: 'Ana Teste', criadoEm: hoje.toIso8601String()),
    );
    repo = AgendamentosRepo(db, agora: () => hoje);
    controller = AgendamentosController(repo, pacientes, agora: () => hoje);
  });
  tearDown(() async {
    controller.dispose();
    await db.close();
  });

  test('carregar pendente não notifica depois de dispose', () async {
    final descartado = AgendamentosController(repo, PacientesRepo(db), agora: () => hoje);
    final carregamento = descartado.carregar();
    descartado.dispose();
    await expectLater(carregamento, completes);
  });

  test('salvar no passado devolve a mensagem de validação', () async {
    expect(await controller.salvar(pacienteId, DateTime(2026, 11, 25, 9)),
        'Agendamento não pode ser no passado.');
    expect(await db.query('agendamentos'), isEmpty);
  });

  test('salvar horário duplicado devolve a mensagem de conflito', () async {
    final horario = DateTime(2026, 11, 27, 9);
    expect(await controller.salvar(pacienteId, horario), isNull);
    expect(await controller.salvar(pacienteId, horario),
        'Já existe agendamento nesse horário para este paciente.');
    expect(await repo.listarProximos(), hasLength(1));
  });

  test('porDia agrupa por data ISO e ordena', () async {
    for (final data in ['2026-11-28T10:00', '2026-11-27T14:30',
      '2026-11-27T09:00', '2026-11-26T08:00', '2026-11-25T09:00']) {
      await repo.criar(Agendamento(pacienteId: pacienteId, dataHora: data,
          criadoEm: hoje.toIso8601String()));
    }
    await controller.carregar();
    expect(controller.porDia.keys.toList(),
        ['2026-11-26', '2026-11-27', '2026-11-28']);
    expect(controller.porDia['2026-11-27']!.map((a) => a.dataHora).toList(),
        ['2026-11-27T09:00', '2026-11-27T14:30']);
    expect(controller.pacientes.single.nome, 'Ana Teste');
  });

  test('salvar hoje permite horário anterior e persiste ISO até minuto', () async {
    expect(await controller.salvar(pacienteId, DateTime(2026, 11, 26, 9, 5, 30)),
        isNull);
    expect(controller.porDia['2026-11-26']!.single.dataHora, '2026-11-26T09:05');
  });

  test('mesmo horário para pacientes diferentes é permitido', () async {
    final outro = await PacientesRepo(db).criar(
      Paciente(nome: 'Bruno Teste', criadoEm: hoje.toIso8601String()),
    );
    final horario = DateTime(2026, 11, 27, 9);
    expect(await controller.salvar(pacienteId, horario), isNull);
    expect(await controller.salvar(outro, horario), isNull);
    expect(controller.porDia['2026-11-27'], hasLength(2));
  });
}
