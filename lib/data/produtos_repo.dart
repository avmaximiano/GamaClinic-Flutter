import 'package:sqflite/sqflite.dart';
import '../domain/erros.dart';
import '../domain/modelos.dart';
import '../domain/regras.dart';

class ProdutosRepo {
  ProdutosRepo(this.db, {DateTime Function()? agora})
      : _agora = agora ?? DateTime.now;

  final Database db;
  final DateTime Function() _agora;

  Future<int> criar(Produto produto) => db.insert('produtos', produto.toMap());

  Future<List<Produto>> listar() async {
    final linhas = await db.query('produtos', orderBy: 'validade ASC');
    return linhas.map(Produto.fromMap).toList();
  }

  Future<Produto?> buscarPorId(int id) async {
    final linhas = await db.query('produtos', where: 'id = ?', whereArgs: [id]);
    if (linhas.isEmpty) return null;
    return Produto.fromMap(linhas.first);
  }

  Future<void> atualizar(Produto produto) async {
    await db.update(
      'produtos',
      produto.toMap(),
      where: 'id = ?',
      whereArgs: [produto.id],
    );
  }

  Future<void> excluir(int id) async {
    try {
      await db.delete('produtos', where: 'id = ?', whereArgs: [id]);
    } on DatabaseException catch (erro) {
      if (erro.toString().toUpperCase().contains('FOREIGN KEY')) {
        throw const DependenciaExistenteError(
          'Produto já foi aplicado em paciente e não pode ser excluído.',
        );
      }
      rethrow;
    }
  }

  /// Quantos produtos da lista estão vencidos na data de hoje.
  int contarVencidos(List<Produto> produtos) {
    final hoje = _agora();
    return produtos.where((p) => produtoVencido(p.validade, hoje)).length;
  }
}
