import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app.dart';
import 'data/agendamentos_repo.dart';
import 'data/db.dart';
import 'data/pacientes_repo.dart';
import 'data/produtos_repo.dart';
import 'ui/inicio/inicio_controller.dart';
import 'ui/pacientes/pacientes_controller.dart';
import 'ui/pacientes/pacientes_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Intl.defaultLocale = 'pt_BR';
  await initializeDateFormatting('pt_BR');

  final db = await abrirBanco();

  final pacientesRepo = PacientesRepo(db);
  final inicioController = InicioController(
    pacientesRepo: pacientesRepo,
    agendamentosRepo: AgendamentosRepo(db),
    produtosRepo: ProdutosRepo(db),
  );
  await inicioController.carregar();

  final pacientesController = PacientesController(pacientesRepo);

  runApp(
    ClinicaApp(
      inicioController: inicioController,
      rotas: {
        '/pacientes': (_) => PacientesPage(controller: pacientesController),
      },
    ),
  );
}
