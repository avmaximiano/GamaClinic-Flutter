import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/agendamentos_repo.dart';
import 'data/aplicacoes_repo.dart';
import 'data/pacientes_repo.dart';
import 'data/produtos_repo.dart';
import 'domain/modelos.dart';
import 'ui/agendamentos/agendamentos_controller.dart';
import 'ui/agendamentos/agendamentos_page.dart';
import 'ui/pacientes/paciente_detalhe_page.dart';
import 'ui/pacientes/paciente_form_page.dart';
import 'ui/pacientes/pacientes_controller.dart';
import 'ui/pacientes/pacientes_page.dart';
import 'ui/produtos/produtos_controller.dart';
import 'ui/produtos/produtos_page.dart';
import 'ui/vincular/vincular_controller.dart';
import 'ui/vincular/vincular_page.dart';

/// Rotas do app, montadas fora do `main()` para poderem ser exercitadas em teste.
///
/// Cada tela é registrada pela tarefa que a cria; rota ausente continua caindo
/// no aviso "Tela em construção." de [ClinicaApp].
Map<String, WidgetBuilder> montarRotas({
  required PacientesRepo pacientesRepo,
  required PacientesController pacientesController,
  required AgendamentosRepo agendamentosRepo,
  required AplicacoesRepo aplicacoesRepo,
  required ProdutosRepo produtosRepo,
}) {
  return {
    '/vincular': (context) {
      final paciente = ModalRoute.of(context)!.settings.arguments! as Paciente;
      return ChangeNotifierProvider(
        create: (_) => VincularController(produtosRepo, aplicacoesRepo),
        child: Builder(
          builder: (context) => VincularPage(
            paciente: paciente,
            controller: context.read<VincularController>(),
          ),
        ),
      );
    },
    '/produtos': (_) => ChangeNotifierProvider(
          create: (_) => ProdutosController(produtosRepo),
          child: Builder(
            builder: (context) => ProdutosPage(
              controller: context.read<ProdutosController>(),
            ),
          ),
        ),
    '/agendamentos': (_) => ChangeNotifierProvider(
          create: (_) => AgendamentosController(agendamentosRepo, pacientesRepo),
          child: Builder(
            builder: (context) => AgendamentosPage(
              controller: context.read<AgendamentosController>(),
            ),
          ),
        ),
    '/pacientes': (context) => PacientesPage(
          controller: pacientesController,
          aoAbrirPaciente: (paciente) =>
              Navigator.of(context).pushNamed('/paciente', arguments: paciente),
        ),
    '/paciente': (context) {
      final paciente = ModalRoute.of(context)!.settings.arguments! as Paciente;
      return PacienteDetalhePage(
        paciente: paciente,
        agendamentosRepo: agendamentosRepo,
        aplicacoesRepo: aplicacoesRepo,
        produtosRepo: produtosRepo,
        aoVincular: () async {
          await Navigator.of(context).pushNamed(
            '/vincular', arguments: paciente,
          );
        },
        aoEditar: () async {
          await Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => PacienteFormPage(
                controller: pacientesController,
                paciente: paciente,
              ),
            ),
          );
          final id = paciente.id;
          return id == null ? null : pacientesRepo.buscarPorId(id);
        },
      );
    },
  };
}
