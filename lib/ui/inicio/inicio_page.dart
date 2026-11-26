import 'package:flutter/material.dart';

import 'inicio_controller.dart';

/// Tela inicial: contadores do dia e atalhos para as seções.
class InicioPage extends StatelessWidget {
  const InicioPage({
    super.key,
    required this.controller,
    this.aoAbrirRota,
  });

  final InicioController controller;
  final void Function(String rota)? aoAbrirRota;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Clínica Ana Carla'),
      ),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          if (controller.carregando) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Contador(
                      chaveValor: const Key('valor-pacientes'),
                      titulo: 'Pacientes',
                      valor: controller.pacientes,
                      icone: Icons.people_outline,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Contador(
                      chaveValor: const Key('valor-agendamentos'),
                      titulo: 'Agendamentos hoje',
                      valor: controller.agendamentosHoje,
                      icone: Icons.event_available_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Contador(
                chaveValor: const Key('valor-vencidos'),
                titulo: 'Produtos vencidos',
                valor: controller.produtosVencidos,
                icone: Icons.warning_amber_outlined,
                destaque: controller.produtosVencidos > 0,
              ),
              const SizedBox(height: 24),
              const Text(
                'Atalhos',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              _Atalho(
                rotulo: 'Pacientes',
                icone: Icons.people_outline,
                aoTocar: () => aoAbrirRota?.call('/pacientes'),
              ),
              _Atalho(
                rotulo: 'Agenda',
                icone: Icons.calendar_month_outlined,
                aoTocar: () => aoAbrirRota?.call('/agendamentos'),
              ),
              _Atalho(
                rotulo: 'Produtos',
                icone: Icons.medication_outlined,
                aoTocar: () => aoAbrirRota?.call('/produtos'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Contador extends StatelessWidget {
  const _Contador({
    required this.chaveValor,
    required this.titulo,
    required this.valor,
    required this.icone,
    this.destaque = false,
  });

  final Key chaveValor;
  final String titulo;
  final int valor;
  final IconData icone;
  final bool destaque;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, color: destaque ? cores.error : cores.primary),
            const SizedBox(height: 8),
            Text(
              titulo,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '$valor',
              key: chaveValor,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: destaque ? cores.error : null,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Atalho extends StatelessWidget {
  const _Atalho({
    required this.rotulo,
    required this.icone,
    required this.aoTocar,
  });

  final String rotulo;
  final IconData icone;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icone),
        title: Text(rotulo),
        trailing: const Icon(Icons.chevron_right),
        onTap: aoTocar,
      ),
    );
  }
}
