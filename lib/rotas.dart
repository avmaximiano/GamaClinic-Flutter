import 'package:flutter/material.dart';

import 'data/agendamentos_repo.dart';
import 'data/aplicacoes_repo.dart';
import 'data/pacientes_repo.dart';
import 'data/produtos_repo.dart';
import 'domain/modelos.dart';
import 'ui/pacientes/paciente_detalhe_page.dart';
import 'ui/pacientes/paciente_form_page.dart';
import 'ui/pacientes/pacientes_controller.dart';
import 'ui/pacientes/pacientes_page.dart';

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
