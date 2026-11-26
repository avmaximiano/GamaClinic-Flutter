import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/pacientes_repo.dart';
import 'package:clinica_app/domain/modelos.dart';
import 'package:clinica_app/ui/pacientes/pacientes_controller.dart';
import 'package:clinica_app/ui/pacientes/pacientes_page.dart';

void main() {
  const agora = '2026-11-26T10:00:00';
  late Database db;
  late PacientesController controller;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    await db.insert('pacientes', {
      'nome': 'Ana Carla',
      'telefone': '14 99999-0000',
      'criado_em': agora,
    });
    await db.insert('pacientes', {'nome': 'Bruno Souza', 'criado_em': agora});
    controller = PacientesController(PacientesRepo(db));
    await controller.carregar();
  });

  tearDown(() async => db.close());

  testWidgets('lista mostra os pacientes e o botão de novo', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: PacientesPage(controller: controller)),
    );
    await tester.pump();

    expect(find.text('Ana Carla'), findsOneWidget);
    expect(find.text('Bruno Souza'), findsOneWidget);
    expect(find.text('Novo paciente'), findsOneWidget);
  });

  testWidgets('busca filtra a lista', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: PacientesPage(controller: controller)),
    );
    await tester.pump();

    // I/O de banco dentro de testWidgets precisa de runAsync: o relógio do
    // teste é falso e futuros reais não completam sozinhos.
    await tester.runAsync(() => controller.definirBusca('bruno'));
    await tester.pump();

    expect(find.text('Bruno Souza'), findsOneWidget);
    expect(find.text('Ana Carla'), findsNothing);
  });

  testWidgets('tocar no paciente abre o detalhe', (tester) async {
    Paciente? aberto;
    await tester.pumpWidget(
      MaterialApp(
        home: PacientesPage(
          controller: controller,
          aoAbrirPaciente: (paciente) => aberto = paciente,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('paciente-1')));
    await tester.pump();

    expect(aberto?.nome, 'Ana Carla');
  });

  testWidgets('lista vazia mostra texto de vazio', (tester) async {
    await tester.runAsync(() async {
      await db.delete('pacientes');
      await controller.definirBusca('');
    });

    await tester.pumpWidget(
      MaterialApp(home: PacientesPage(controller: controller)),
    );
    await tester.pump();

    expect(find.text('Nenhum paciente cadastrado.'), findsOneWidget);
  });
}
