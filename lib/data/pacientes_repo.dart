import 'package:sqflite/sqflite.dart';
import '../domain/erros.dart';
import '../domain/modelos.dart';

/// Remove acentos e caixa para comparar nomes na busca.
String normalizarTexto(String texto) {
  const comAcento = 'áàâãäéèêëíìîïóòôõöúùûüçÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ';
  const semAcento = 'aaaaaeeeeiiiiooooouuuucAAAAAEEEEIIIIOOOOOUUUUC';

  final buffer = StringBuffer();
  for (final caractere in texto.split('')) {
    final indice = comAcento.indexOf(caractere);
    buffer.write(indice >= 0 ? semAcento[indice] : caractere);
  }
  return buffer.toString().toLowerCase().trim();
}

class PacientesRepo {
  PacientesRepo(this.db);

  final Database db;

  Future<int> criar(Paciente paciente) =>
      db.insert('pacientes', paciente.toMap());

  Future<List<Paciente>> listar({String busca = ''}) async {
    final linhas = await db.query('pacientes', orderBy: 'nome COLLATE NOCASE');
    final pacientes = linhas.map(Paciente.fromMap).toList();

    final termo = normalizarTexto(busca);
    if (termo.isEmpty) return pacientes;

    return pacientes
        .where((paciente) => normalizarTexto(paciente.nome).contains(termo))
        .toList();
  }

  Future<Paciente?> buscarPorId(int id) async {
    final linhas = await db.query('pacientes', where: 'id = ?', whereArgs: [id]);
    if (linhas.isEmpty) return null;
    return Paciente.fromMap(linhas.first);
  }

  Future<void> atualizar(Paciente paciente) async {
    await db.update(
      'pacientes',
      paciente.toMap(),
      where: 'id = ?',
      whereArgs: [paciente.id],
    );
  }

  Future<void> excluir(int id) async {
    try {
      await db.delete('pacientes', where: 'id = ?', whereArgs: [id]);
    } on DatabaseException catch (erro) {
      if (erro.toString().toUpperCase().contains('FOREIGN KEY')) {
        throw const DependenciaExistenteError(
          'Paciente possui agendamento ou aplicação registrada e não pode ser excluído.',
        );
      }
      rethrow;
    }
  }
}
