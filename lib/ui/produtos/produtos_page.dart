import 'package:flutter/material.dart';

import '../../domain/modelos.dart';
import '../../domain/regras.dart';
import '../widgets/formatos.dart';
import 'produto_form_page.dart';
import 'produtos_controller.dart';

class ProdutosPage extends StatefulWidget {
  const ProdutosPage({super.key, required this.controller});

  final ProdutosController controller;

  @override
  State<ProdutosPage> createState() => _ProdutosPageState();
}

class _ProdutosPageState extends State<ProdutosPage> {
  @override
  void initState() {
    super.initState();
    if (widget.controller.carregando) widget.controller.carregar();
  }

  Future<void> _confirmarExclusao(Produto produto) async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Excluir produto'),
        content: Text('Excluir ${produto.nome}?'),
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
    if (confirmou != true || !mounted) return;
    final erro = await widget.controller.excluir(produto.id!);
    if (!mounted) return;
    if (erro != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erro)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Produtos')),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          if (controller.carregando) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.lista.isEmpty) {
            return const Center(child: Text('Nenhum produto cadastrado.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: controller.lista.length,
            itemBuilder: (context, indice) {
              final produto = controller.lista[indice];
              return ListTile(
                key: Key('produto-${produto.id}'),
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(builder: (_) => ProdutoFormPage(
                    controller: controller, produto: produto,
                  )),
                ),
                title: Text(produto.nome),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Lote: ${produto.lote}\n'
                        'Validade: ${formatarDataBr(produto.validade)}\n'
                        '${formatarPreco(produto.precoCentavos)}'),
                    Text(produto.quantidadeEmEstoque == 0 ? 'Sem estoque'
                        : 'Estoque: ${produto.quantidadeEmEstoque} un.',
                      style: produto.quantidadeEmEstoque == 0
                          ? TextStyle(color: Theme.of(context).colorScheme.error) : null),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (controller.vencido(produto))
                      Chip(
                        label: Text('VENCIDO', style: TextStyle(color: Colors.red.shade900)),
                        backgroundColor: Colors.red.shade100,
                      ),
                    IconButton(
                      tooltip: 'Excluir',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _confirmarExclusao(produto),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(builder: (_) => ProdutoFormPage(controller: controller)),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Novo produto'),
      ),
    );
  }
}
