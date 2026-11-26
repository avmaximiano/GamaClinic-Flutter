import 'package:flutter/material.dart';

import '../../domain/modelos.dart';
import 'paciente_form_page.dart';
import 'pacientes_controller.dart';

/// Lista de pacientes com busca, edição e exclusão.
class PacientesPage extends StatefulWidget {
  const PacientesPage({
    super.key,
    required this.controller,
    this.aoAbrirPaciente,
  });

  final PacientesController controller;

  /// Abre o detalhe do paciente. Sem callback, o toque cai no formulário de
  /// edição (comportamento anterior à tela de detalhe).
  final void Function(Paciente paciente)? aoAbrirPaciente;

  @override
  State<PacientesPage> createState() => _PacientesPageState();
}

class _PacientesPageState extends State<PacientesPage> {
  @override
  void initState() {
    super.initState();
    if (widget.controller.carregando) {
      widget.controller.carregar();
    }
  }

  Future<void> _abrirFormulario([Paciente? paciente]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PacienteFormPage(
          controller: widget.controller,
          paciente: paciente,
        ),
      ),
    );
  }

  Future<void> _confirmarExclusao(Paciente paciente) async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Excluir paciente'),
        content: Text('Excluir ${paciente.nome}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmou != true) return;

    final erro = await widget.controller.excluir(paciente.id!);
    if (!mounted) return;
    if (erro != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erro)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pacientes')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              key: const Key('busca-pacientes'),
              decoration: const InputDecoration(
                labelText: 'Buscar por nome',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: widget.controller.definirBusca,
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.controller,
              builder: (context, _) {
                if (widget.controller.carregando) {
                  return const Center(child: CircularProgressIndicator());
                }
                final lista = widget.controller.lista;
                if (lista.isEmpty) {
                  return const Center(
                    child: Text('Nenhum paciente cadastrado.'),
                  );
                }
                return ListView.builder(
                  itemCount: lista.length,
                  itemBuilder: (context, indice) {
                    final paciente = lista[indice];
                    return ListTile(
                      key: Key('paciente-${paciente.id}'),
                      leading: const CircleAvatar(child: Icon(Icons.person)),
                      title: Text(paciente.nome),
                      subtitle: Text(paciente.telefone ?? 'sem telefone'),
                      onTap: () {
                        final aoAbrir = widget.aoAbrirPaciente;
                        if (aoAbrir != null) {
                          aoAbrir(paciente);
                          return;
                        }
                        _abrirFormulario(paciente);
                      },
                      trailing: IconButton(
                        tooltip: 'Excluir',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _confirmarExclusao(paciente),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add),
        label: const Text('Novo paciente'),
      ),
    );
  }
}
