import 'package:flutter/material.dart';

import '../../data/agendamentos_repo.dart' show formatarData;
import '../../domain/modelos.dart';
import '../../domain/regras.dart';
import '../widgets/formatos.dart';
import 'vincular_controller.dart';

class VincularPage extends StatefulWidget {
  const VincularPage({super.key, required this.paciente, required this.controller});

  final Paciente paciente;
  final VincularController controller;

  @override
  State<VincularPage> createState() => _VincularPageState();
}

class _VincularPageState extends State<VincularPage> {
  final _observacoes = TextEditingController();
  final _quantidade = TextEditingController(text: '1');
  late String _data;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _data = formatarData(widget.controller.agora());
    if (widget.controller.carregando) widget.controller.carregar();
  }

  @override
  void dispose() {
    _observacoes.dispose();
    _quantidade.dispose();
    super.dispose();
  }

  Future<void> _escolherData() async {
    final agora = widget.controller.agora();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final escolhida = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(_data),
      firstDate: DateTime(2020),
      lastDate: hoje,
    );
    if (escolhida != null && mounted) {
      setState(() => _data = formatarData(escolhida));
    }
  }

  Future<void> _salvar() async {
    final produto = widget.controller.selecionado;
    if (_salvando || produto == null || widget.controller.vencido(produto)) return;
    setState(() => _salvando = true);
    try {
      final erro = await widget.controller.salvar(
        pacienteId: widget.paciente.id!,
        produto: produto,
        data: DateTime.parse(_data),
        quantidadeTexto: _quantidade.text,
        observacoes: _observacoes.text.isEmpty ? null : _observacoes.text,
      );
      if (!mounted) return;
      if (erro != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erro)));
      } else {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Vincular produto')),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final selecionado = controller.selecionado;
          final podeSalvar = !_salvando && selecionado != null &&
              validarAplicacao(produto: selecionado, data: DateTime.parse(_data),
                hoje: controller.agora()) == null &&
              controller.quantidadeOk(selecionado, _quantidade.text);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(widget.paciente.nome, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              const Text('Produto'),
              if (controller.carregando)
                const Center(child: CircularProgressIndicator())
              else if (controller.produtos.isEmpty)
                const Text('Nenhum produto cadastrado.')
              else
                for (final produto in controller.produtos)
                  ListTile(
                    key: Key('produto-${produto.id}'),
                    enabled: !controller.vencido(produto) &&
                        produto.quantidadeEmEstoque > 0 && !_salvando,
                    selected: selecionado?.id == produto.id,
                    onTap: controller.vencido(produto) ||
                        produto.quantidadeEmEstoque == 0 || _salvando
                        ? null : () {
                          _quantidade.text = '1';
                          controller.selecionar(produto);
                        },
                    leading: Icon(selecionado?.id == produto.id
                        ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                    title: Text(produto.nome),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Lote: ${produto.lote} — Validade: ${formatarDataBr(produto.validade)}'),
                        Text('Estoque: ${produto.quantidadeEmEstoque} un.'),
                        if (produto.quantidadeEmEstoque == 0)
                          Text('SEM ESTOQUE — não pode ser vinculado',
                            style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        if (controller.vencido(produto))
                          Text('VENCIDO — não pode ser vinculado',
                            style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      ],
                    ),
                  ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Data da aplicação'),
                subtitle: Text(formatarDataBr(_data)),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: _salvando ? null : _escolherData,
              ),
              TextField(
                key: const Key('campo-quantidade'),
                controller: _quantidade,
                enabled: !_salvando,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantidade'),
                onChanged: (_) => setState(() {}),
              ),
              TextField(
                controller: _observacoes,
                enabled: !_salvando,
                decoration: const InputDecoration(labelText: 'Observação (opcional)'),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: podeSalvar ? _salvar : null,
                  child: const Text('Salvar')),
            ],
          );
        },
      ),
    );
  }
}
