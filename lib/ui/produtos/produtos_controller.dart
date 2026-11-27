import 'package:flutter/foundation.dart';

import '../../data/produtos_repo.dart';
import '../../domain/erros.dart';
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

  Future<String?> excluir(int id) async {
    try {
      await repo.excluir(id);
    } on DependenciaExistenteError catch (erro) {
      return erro.mensagem;
    }
    await carregar();
    return null;
  }

  bool vencido(Produto produto) => produtoVencido(produto.validade, agora());

  Future<String?> salvar({
    Produto? existente,
    required String nome,
    required String lote,
    required String validade,
    required String precoTexto,
    required String quantidadeTexto,
  }) async {
    final centavos = parsePrecoCentavos(precoTexto);
    final recusa = validarProduto(
      nome: nome,
      lote: lote,
      validade: validade,
      precoCentavos: centavos,
    );
    if (recusa != null) return recusa;
    final quantidade = parseQuantidade(quantidadeTexto);
    if (quantidade == null) return 'Informe a quantidade em estoque.';
    final produto = Produto(
      id: existente?.id,
      nome: nome.trim(),
      lote: lote.trim(),
      validade: validade,
      precoCentavos: centavos!,
      quantidadeEmEstoque: quantidade,
      criadoEm: existente?.criadoEm ?? agora().toIso8601String(),
    );
    if (existente == null) {
      await repo.criar(produto);
    } else {
      await repo.atualizar(produto);
    }
    await carregar();
    return null;
  }
}
