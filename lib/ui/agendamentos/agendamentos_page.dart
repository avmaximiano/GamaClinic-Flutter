import 'package:flutter/material.dart';

import '../../data/agendamentos_repo.dart';
import '../../domain/modelos.dart';
import '../widgets/formatos.dart';
import 'agendamento_form_page.dart';
import 'agendamentos_controller.dart';

class AgendamentosPage extends StatefulWidget {
  const AgendamentosPage({super.key, required this.controller, this.aoAbrirPaciente});

  final AgendamentosController controller;
  final Future<void> Function(Paciente)? aoAbrirPaciente;

  @override
  State<AgendamentosPage> createState() => _AgendamentosPageState();
}

class _AgendamentosPageState extends State<AgendamentosPage> {
  @override
  void initState() {
    super.initState();
    if (widget.controller.carregando) widget.controller.carregar();
  }

  String _cabecalho(String dia) {
    final agora = widget.controller.agora();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    if (dia == formatarData(hoje)) return 'Hoje';
    if (dia == formatarData(DateTime(hoje.year, hoje.month, hoje.day + 1))) {
      return 'Amanhã';
    }
    return formatarDataBr(dia).substring(0, 5);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Agendamentos')),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          if (controller.carregando) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.porDia.isEmpty) {
            return const Center(child: Text('Nenhum agendamento a partir de hoje.'));
          }
          final pacientes = {for (final p in controller.pacientes) p.id: p};
          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              for (final grupo in controller.porDia.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(_cabecalho(grupo.key),
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                for (final agendamento in grupo.value)
                  ListTile(
                    leading: Text(agendamento.dataHora.substring(11, 16)),
                    title: Text(pacientes[agendamento.pacienteId]?.nome ?? 'Paciente'),
                    onTap: () async {
                      final paciente = pacientes[agendamento.pacienteId];
                      final callback = widget.aoAbrirPaciente;
                      if (paciente == null || callback == null) return;
                      await callback(paciente);
                      if (!mounted) return;
                      await controller.carregar();
                    },
                  ),
              ],
            ],
          );
        },
      ),
      floatingActionButton: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => FloatingActionButton.extended(
          onPressed: controller.carregando
              ? null
              : () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => AgendamentoFormPage(controller: controller),
                    ),
                  ),
          icon: const Icon(Icons.add),
          label: const Text('Novo agendamento'),
        ),
      ),
    );
  }
}
