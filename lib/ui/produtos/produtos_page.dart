import 'package:flutter/material.dart';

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
                title: Text(produto.nome),
                subtitle: Text('Lote: ${produto.lote}\n'
                    'Validade: ${formatarDataBr(produto.validade)}\n'
                    '${formatarPreco(produto.precoCentavos)}'),
                trailing: controller.vencido(produto)
                    ? Chip(
                        label: Text('VENCIDO', style: TextStyle(color: Colors.red.shade900)),
                        backgroundColor: Colors.red.shade100,
                      )
                    : null,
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
