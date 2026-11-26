import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app.dart';
import 'data/agendamentos_repo.dart';
import 'data/aplicacoes_repo.dart';
import 'data/db.dart';
import 'data/pacientes_repo.dart';
import 'data/produtos_repo.dart';
import 'data/seed.dart';
import 'rotas.dart';
import 'ui/inicio/inicio_controller.dart';
import 'ui/pacientes/pacientes_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Intl.defaultLocale = 'pt_BR';
  await initializeDateFormatting('pt_BR');

  final db = await abrirBanco();
  if (const bool.fromEnvironment('SEED')) {
    await semearDemo(db);
  }

  final pacientesRepo = PacientesRepo(db);
  final agendamentosRepo = AgendamentosRepo(db);
  final produtosRepo = ProdutosRepo(db);
  final aplicacoesRepo = AplicacoesRepo(db);

  final inicioController = InicioController(
    pacientesRepo: pacientesRepo,
    agendamentosRepo: agendamentosRepo,
    produtosRepo: produtosRepo,
  );
  await inicioController.carregar();

  final pacientesController = PacientesController(pacientesRepo);

  runApp(
    ClinicaApp(
      inicioController: inicioController,
      rotas: montarRotas(
        pacientesRepo: pacientesRepo,
        pacientesController: pacientesController,
        agendamentosRepo: agendamentosRepo,
        aplicacoesRepo: aplicacoesRepo,
        produtosRepo: produtosRepo,
      ),
    ),
  );
}
