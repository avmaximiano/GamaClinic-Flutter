import 'package:sqflite/sqflite.dart';
import '../domain/erros.dart';
import '../domain/modelos.dart';
import '../domain/regras.dart';
import 'agendamentos_repo.dart' show formatarData;

/// Registra aplicações de produtos em pacientes.
///
/// Reexecuta [validarAplicacao] aqui: a tela bloqueia, mas o repositório é a
/// segunda barreira para qualquer chamada que contorne a interface.
class AplicacoesRepo {
  AplicacoesRepo(this.db, {DateTime Function()? agora})
      : _agora = agora ?? DateTime.now;

  final Database db;
  final DateTime Function() _agora;

  Future<int> criar({
    required int pacienteId,
    required Produto produto,
    required DateTime data,
    required int quantidade,
    String? observacoes,
  }) async {
    return db.transaction((txn) async {
      final atual = await _produtoAtual(txn, produto);

      final recusa = validarAplicacao(
        produto: atual,
        data: data,
        hoje: _agora(),
      );
      if (recusa != null) {
        if (produtoVencido(atual.validade, _agora())) {
          throw const ProdutoVencidoError();
        }
        throw ArgumentError(recusa);
      }

      final recusaQuantidade = validarQuantidadeEstoque(
        quantidade: quantidade, saldo: atual.quantidadeEmEstoque);
      if (recusaQuantidade != null) {
        throw EstoqueInsuficienteError(recusaQuantidade);
      }
      final alteradas = await txn.rawUpdate(
        'UPDATE produtos SET quantidade_em_estoque = quantidade_em_estoque - ? '
        'WHERE id = ? AND quantidade_em_estoque >= ?',
        [quantidade, atual.id, quantidade],
      );
      if (alteradas != 1) {
        throw EstoqueInsuficienteError(
          atual.quantidadeEmEstoque == 1
              ? 'Estoque insuficiente: resta 1 unidade.'
              : 'Estoque insuficiente: restam ${atual.quantidadeEmEstoque} unidades.');
      }
      return txn.insert('aplicacoes', {
        'quantidade': quantidade,
        'paciente_id': pacienteId,
        'produto_id': atual.id,
        'data': formatarData(data),
        'observacoes': observacoes,
        'criado_em': formatarData(_agora()),
      });
    });
  }

  Future<List<Aplicacao>> listarPorPaciente(int pacienteId) async {
    final linhas = await db.query(
      'aplicacoes',
      where: 'paciente_id = ?',
      whereArgs: [pacienteId],
      orderBy: 'data DESC, id DESC',
    );
    return linhas.map(Aplicacao.fromMap).toList();
  }

  Future<Produto> _produtoAtual(Transaction txn, Produto produto) async {
    if (produto.id == null) {
      throw ArgumentError('Produto precisa estar salvo para ser vinculado.');
    }
    final linhas = await txn.query(
      'produtos',
      where: 'id = ?',
      whereArgs: [produto.id],
    );
    if (linhas.isEmpty) {
      throw ArgumentError('Produto não encontrado.');
    }
    return Produto.fromMap(linhas.first);
  }
}
