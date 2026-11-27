import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/agendamentos_repo.dart';
import '../../domain/modelos.dart';
import '../../domain/regras.dart';
import '../widgets/formatos.dart';
import 'produtos_controller.dart';

class ProdutoFormPage extends StatefulWidget {
  const ProdutoFormPage({super.key, required this.controller, this.produto});

  final ProdutosController controller;
  final Produto? produto;

  @override
  State<ProdutoFormPage> createState() => _ProdutoFormPageState();
}

class _ProdutoFormPageState extends State<ProdutoFormPage> {
  final _nome = TextEditingController();
  final _lote = TextEditingController();
  final _preco = TextEditingController();
  final _quantidade = TextEditingController(text: '0');
  String? _validade;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final produto = widget.produto;
    if (produto == null) return;
    _nome.text = produto.nome;
    _lote.text = produto.lote;
    _quantidade.text = produto.quantidadeEmEstoque.toString();
    _validade = produto.validade;
    _preco.text = formatarPreco(produto.precoCentavos).replaceFirst('R\$ ', '');
  }

  @override
  void dispose() {
    _nome.dispose();
    _lote.dispose();
    _preco.dispose();
    _quantidade.dispose();
    super.dispose();
  }

  Future<void> _escolherValidade() async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _validade == null ? widget.controller.agora() : DateTime.parse(_validade!),
      firstDate: DateTime(1900),
      lastDate: DateTime(widget.controller.agora().year + 100, 12, 31),
      helpText: 'Validade do produto',
    );
    if (!mounted || escolhida == null) return;
    setState(() => _validade = formatarData(escolhida));
  }

  Future<void> _salvar() async {
    setState(() => _salvando = true);
    final erro = await widget.controller.salvar(
      existente: widget.produto,
      nome: _nome.text,
      lote: _lote.text,
      validade: _validade ?? '',
      precoTexto: _preco.text,
      quantidadeTexto: _quantidade.text,
    );
    if (!mounted) return;
    setState(() => _salvando = false);
    if (erro != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(erro)));
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.produto == null ? 'Novo produto' : 'Editar produto')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('campo-nome'),
            controller: _nome,
            enabled: !_salvando,
            decoration: const InputDecoration(labelText: 'Nome do produto', border: OutlineInputBorder()),
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('campo-lote'),
            controller: _lote,
            enabled: !_salvando,
            decoration: const InputDecoration(labelText: 'Lote', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          ListTile(
            key: const Key('campo-validade'),
            leading: const Icon(Icons.calendar_today),
            title: const Text('Validade'),
            subtitle: Text(_validade == null ? 'Selecionar' : formatarDataBr(_validade)),
            onTap: _salvando ? null : _escolherValidade,
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('campo-preco'),
            controller: _preco,
            enabled: !_salvando,
            decoration: const InputDecoration(labelText: 'Preço', prefixText: 'R\$ ',
              hintText: '0,00', border: OutlineInputBorder()),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            // Preserva separadores (e sinal) para o domínio recusar entradas
            // inválidas, em vez de reinterpretar 12.5 como outro valor.
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,-]'))],
          ),
          const SizedBox(height: 20),
          TextField(
            key: const Key('campo-quantidade-estoque'),
            controller: _quantidade,
            enabled: !_salvando,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Quantidade em estoque', border: OutlineInputBorder()),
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
