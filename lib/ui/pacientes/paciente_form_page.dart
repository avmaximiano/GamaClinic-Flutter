import 'package:flutter/material.dart';

import '../../domain/modelos.dart';
import '../widgets/formatos.dart';
import 'pacientes_controller.dart';

/// Cadastro e edição de paciente.
class PacienteFormPage extends StatefulWidget {
  const PacienteFormPage({
    super.key,
    required this.controller,
    this.paciente,
  });

  final PacientesController controller;
  final Paciente? paciente;

  bool get editando => paciente != null;

  @override
  State<PacienteFormPage> createState() => _PacienteFormPageState();
}

class _PacienteFormPageState extends State<PacienteFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nome;
  late final TextEditingController _telefone;
  late final TextEditingController _observacoes;
  String? _nascimento;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final paciente = widget.paciente;
    _nome = TextEditingController(text: paciente?.nome ?? '');
    _telefone = TextEditingController(text: paciente?.telefone ?? '');
    _observacoes = TextEditingController(text: paciente?.observacoes ?? '');
    _nascimento = paciente?.nascimento;
  }

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    _observacoes.dispose();
    super.dispose();
  }

  Future<void> _escolherNascimento() async {
    final atual = _nascimento == null ? null : DateTime.tryParse(_nascimento!);
    final escolhida = await showDatePicker(
      context: context,
      initialDate: atual ?? DateTime(1990),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      helpText: 'Data de nascimento',
    );
    if (escolhida == null) return;
    setState(() {
      _nascimento = '${escolhida.year.toString().padLeft(4, '0')}-'
          '${escolhida.month.toString().padLeft(2, '0')}-'
          '${escolhida.day.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _salvando = true);

    final paciente = Paciente(
      id: widget.paciente?.id,
      nome: _nome.text,
      telefone: _telefone.text.trim().isEmpty ? null : _telefone.text.trim(),
      nascimento: _nascimento,
      observacoes:
          _observacoes.text.trim().isEmpty ? null : _observacoes.text.trim(),
      criadoEm: widget.paciente?.criadoEm ?? DateTime.now().toIso8601String(),
    );

    final erro = await widget.controller.salvar(paciente);
    if (!mounted) return;
    setState(() => _salvando = false);

    if (erro != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erro)));
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.editando ? 'Editar paciente' : 'Novo paciente'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('campo-nome'),
              controller: _nome,
              decoration: const InputDecoration(
                labelText: 'Nome completo',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (valor) =>
                  (valor == null || valor.trim().isEmpty)
                      ? 'Informe o nome do paciente.'
                      : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('campo-telefone'),
              controller: _telefone,
              decoration: const InputDecoration(
                labelText: 'Telefone',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _escolherNascimento,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Data de nascimento',
                  border: OutlineInputBorder(),
                ),
                child: Text(
                  _nascimento == null
                      ? 'Selecionar'
                      : formatarDataBr(_nascimento),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _observacoes,
              decoration: const InputDecoration(
                labelText: 'Observações',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('salvar-paciente'),
              onPressed: _salvando ? null : _salvar,
              icon: const Icon(Icons.check),
              label: Text(_salvando ? 'Salvando...' : 'Salvar'),
            ),
          ],
        ),
      ),
    );
  }
}
