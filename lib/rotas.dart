import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/agendamentos_repo.dart';
import 'data/aplicacoes_repo.dart';
import 'data/pacientes_repo.dart';
import 'data/produtos_repo.dart';
import 'domain/modelos.dart';
import 'ui/agenda_hoje/agenda_hoje_controller.dart';
import 'ui/agenda_hoje/agenda_hoje_page.dart';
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
///
/// [agora] congela o relógio dos controllers criados aqui. Sem ele, um teste
/// com repositórios de relógio fixo vê o controller em outra data — e o
/// vínculo é recusado como "data futura" na virada do dia.
Map<String, WidgetBuilder> montarRotas({
  required PacientesRepo pacientesRepo,
  required PacientesController pacientesController,
  required AgendamentosRepo agendamentosRepo,
  required AplicacoesRepo aplicacoesRepo,
  required ProdutosRepo produtosRepo,
  DateTime Function()? agora,
}) {
  return {
    '/vincular': (context) {
      final paciente = ModalRoute.of(context)!.settings.arguments! as Paciente;
      return ChangeNotifierProvider(
        create: (_) => VincularController(produtosRepo, aplicacoesRepo,
            agora: agora),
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
    '/agenda-hoje': (_) => ChangeNotifierProvider(
          create: (_) => AgendaHojeController(agendamentosRepo, pacientesRepo,
              agora: agora),
          child: Builder(
            builder: (context) => AgendaHojePage(
              controller: context.read<AgendaHojeController>(),
              aoAbrirPaciente: (paciente) async {
                await Navigator.of(context).pushNamed('/paciente', arguments: paciente);
              },
              aoVincular: (paciente) async {
                await Navigator.of(context).pushNamed('/vincular', arguments: paciente);
              },
            ),
          ),
        ),
    '/agendamentos': (_) => ChangeNotifierProvider(
          create: (_) => AgendamentosController(agendamentosRepo, pacientesRepo,
              agora: agora),
          child: Builder(
            builder: (context) => AgendamentosPage(
              controller: context.read<AgendamentosController>(),
              aoAbrirPaciente: (paciente) async {
                await Navigator.of(context).pushNamed('/paciente', arguments: paciente);
              },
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
