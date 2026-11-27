import 'package:flutter/material.dart';

import '../../domain/modelos.dart';
import 'agenda_hoje_controller.dart';

class AgendaHojePage extends StatefulWidget {
  const AgendaHojePage({
    super.key,
    required this.controller,
    this.aoAbrirPaciente,
    this.aoVincular,
  });

  final AgendaHojeController controller;
  final Future<void> Function(Paciente)? aoAbrirPaciente;
  final Future<void> Function(Paciente)? aoVincular;

  @override
  State<AgendaHojePage> createState() => _AgendaHojePageState();
}

class _AgendaHojePageState extends State<AgendaHojePage> {
  @override
  void initState() {
    super.initState();
    if (widget.controller.carregando) widget.controller.carregar();
  }

  Future<void> _abrir(
      Paciente? paciente, Future<void> Function(Paciente)? callback) async {
    if (paciente == null || callback == null) return;
    await callback(paciente);
    if (!mounted) return;
    await widget.controller.carregar();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Agendamentos de hoje')),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          if (controller.carregando) {
            return const Center(child: CircularProgressIndicator());
          }
          return RefreshIndicator(
            onRefresh: controller.carregar,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (controller.agendamentos.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('Nenhum agendamento para hoje.')),
                  ),
                for (final agendamento in controller.agendamentos)
                  ListTile(
                    key: Key('hoje-agendamento-${agendamento.id}'),
                    leading: Text(agendamento.dataHora.substring(11, 16)),
                    title: Text(controller.pacienteDe(agendamento.pacienteId)?.nome
                        ?? 'Paciente'),
                    onTap: () => _abrir(
                      controller.pacienteDe(agendamento.pacienteId),
                      widget.aoAbrirPaciente,
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.medication_outlined),
                      tooltip: 'Vincular produto',
                      onPressed: () => _abrir(
                        controller.pacienteDe(agendamento.pacienteId),
                        widget.aoVincular,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
