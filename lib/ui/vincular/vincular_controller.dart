import 'package:flutter/foundation.dart';

import '../../data/aplicacoes_repo.dart';
import '../../data/produtos_repo.dart';
import '../../domain/erros.dart';
import '../../domain/modelos.dart';
import '../../domain/regras.dart';

class VincularController extends ChangeNotifier {
  VincularController(this.produtosRepo, this.aplicacoesRepo,
      {DateTime Function()? agora})
      : agora = agora ?? DateTime.now;

  final ProdutosRepo produtosRepo;
  final AplicacoesRepo aplicacoesRepo;
  final DateTime Function() agora;

  List<Produto> produtos = const [];
  Produto? selecionado;
  bool carregando = true;
  bool _descartado = false;

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }

  Future<void> carregar() async {
    produtos = await produtosRepo.listar();
    carregando = false;
    if (!_descartado) notifyListeners();
  }

  bool vencido(Produto produto) => produtoVencido(produto.validade, agora());

  void selecionar(Produto produto) {
    if (vencido(produto) || produto.quantidadeEmEstoque == 0) return;
    selecionado = produto;
    if (!_descartado) notifyListeners();
  }

  bool quantidadeOk(Produto produto, String texto) {
    final quantidade = parseQuantidade(texto);
    return quantidade != null &&
        validarQuantidadeEstoque(quantidade: quantidade,
          saldo: produto.quantidadeEmEstoque) == null;
  }

  Future<String?> salvar({
    required int pacienteId,
    required Produto produto,
    required DateTime data,
    required String quantidadeTexto,
    String? observacoes,
  }) async {
    final recusa = validarAplicacao(produto: produto, data: data, hoje: agora());
    if (recusa != null) return recusa;
    final quantidade = parseQuantidade(quantidadeTexto);
    if (quantidade == null) return 'Informe a quantidade.';
    final recusaQuantidade = validarQuantidadeEstoque(
      quantidade: quantidade, saldo: produto.quantidadeEmEstoque);
    if (recusaQuantidade != null) return recusaQuantidade;
    try {
      await aplicacoesRepo.criar(
        pacienteId: pacienteId,
        produto: produto,
        data: data,
        quantidade: quantidade,
        observacoes: observacoes,
      );
    } on ProdutoVencidoError catch (erro) {
      return erro.mensagem;
    } on EstoqueInsuficienteError catch (erro) {
      return erro.mensagem;
    }
    return null;
  }
}
