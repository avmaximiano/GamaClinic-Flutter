import 'package:flutter/foundation.dart';

import '../../data/produtos_repo.dart';
import '../../domain/modelos.dart';
import '../../domain/regras.dart';

class ProdutosController extends ChangeNotifier {
  ProdutosController(this.repo, {DateTime Function()? agora})
      : agora = agora ?? DateTime.now;

  final ProdutosRepo repo;
  final DateTime Function() agora;

  List<Produto> lista = const [];
  bool carregando = true;
  bool _descartado = false;

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }

  Future<void> carregar() async {
    lista = await repo.listar();
    carregando = false;
    if (!_descartado) notifyListeners();
  }

  bool vencido(Produto produto) => produtoVencido(produto.validade, agora());

  Future<String?> salvar({
    required String nome,
    required String lote,
    required String validade,
    required String precoTexto,
  }) async {
    final centavos = parsePrecoCentavos(precoTexto);
    final recusa = validarProduto(
      nome: nome,
      lote: lote,
      validade: validade,
      precoCentavos: centavos,
    );
    if (recusa != null) return recusa;
    await repo.criar(Produto(
      nome: nome.trim(),
      lote: lote.trim(),
      validade: validade,
      precoCentavos: centavos!,
      criadoEm: agora().toIso8601String(),
    ));
    await carregar();
    return null;
  }
}
