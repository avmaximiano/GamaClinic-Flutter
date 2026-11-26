import 'package:flutter/material.dart';

import '../../data/agendamentos_repo.dart';
import '../widgets/formatos.dart';
import 'agendamentos_controller.dart';

class AgendamentoFormPage extends StatefulWidget {
  const AgendamentoFormPage({super.key, required this.controller});

  final AgendamentosController controller;

  @override
  State<AgendamentoFormPage> createState() => _AgendamentoFormPageState();
}

class _AgendamentoFormPageState extends State<AgendamentoFormPage> {
  int? _pacienteId;
  DateTime? _data;
  TimeOfDay? _hora;
  bool _salvando = false;

  Future<void> _escolherData() async {
    final agora = widget.controller.agora();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final data = await showDatePicker(
      context: context,
      initialDate: _data ?? hoje,
      firstDate: hoje,
      lastDate: DateTime(hoje.year + 100, 12, 31),
      helpText: 'Data do agendamento',
    );
    if (!mounted || data == null) return;
    setState(() => _data = data);
  }

  Future<void> _escolherHora() async {
    final hora = await showTimePicker(
      context: context,
      initialTime: _hora ?? const TimeOfDay(hour: 9, minute: 0),
      helpText: 'Hora do agendamento',
    );
    if (!mounted || hora == null) return;
    setState(() => _hora = hora);
  }

  void _erro(String mensagem) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _salvar() async {
    if (_pacienteId == null) {
      _erro('Selecione o paciente.');
      return;
    }
    final data = _data;
    final hora = _hora;
    if (data == null || hora == null) {
      _erro('Selecione a data e a hora.');
      return;
    }
    setState(() => _salvando = true);
    final erro = await widget.controller.salvar(_pacienteId!,
      DateTime(data.year, data.month, data.day, hora.hour, hora.minute));
    if (!mounted) return;
    setState(() => _salvando = false);
    if (erro != null) {
      _erro(erro);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final pacientes = widget.controller.pacientes;
    return Scaffold(
      appBar: AppBar(title: const Text('Novo agendamento')),
      body: pacientes.isEmpty
          ? const Center(child: Text('Cadastre um paciente antes de agendar.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<int>(
                  key: const Key('campo-paciente'),
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Paciente', border: OutlineInputBorder()),
                  items: [for (final p in pacientes)
                    DropdownMenuItem(value: p.id, child: Text(p.nome))],
                  onChanged: _salvando ? null : (valor) => setState(() => _pacienteId = valor),
                ),
                const SizedBox(height: 16),
                ListTile(
                  key: const Key('campo-data'),
                  leading: const Icon(Icons.calendar_today),
                  title: const Text('Data'),
                  subtitle: Text(_data == null ? 'Selecionar' : formatarDataBr(formatarData(_data!))),
                  onTap: _salvando ? null : _escolherData,
                ),
                ListTile(
                  key: const Key('campo-hora'),
                  leading: const Icon(Icons.access_time),
                  title: const Text('Hora'),
                  subtitle: Text(_hora == null ? 'Selecionar' : '${_hora!.hour.toString().padLeft(2, '0')}:${_hora!.minute.toString().padLeft(2, '0')}'),
                  onTap: _salvando ? null : _escolherHora,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _salvando ? null : _salvar,
                  icon: const Icon(Icons.check),
                  label: Text(_salvando ? 'Salvando...' : 'Salvar'),
                ),
              ],
            ),
    );
  }
}
