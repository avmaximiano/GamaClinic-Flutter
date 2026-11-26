import 'package:sqflite/sqflite.dart';
import '../domain/erros.dart';
import '../domain/modelos.dart';

/// Converte DateTime em `YYYY-MM-DDTHH:MM`, o formato do schema.
String formatarDataHora(DateTime dataHora) {
  final dia = dataHora.day.toString().padLeft(2, '0');
  final mes = dataHora.month.toString().padLeft(2, '0');
  final hora = dataHora.hour.toString().padLeft(2, '0');
  final minuto = dataHora.minute.toString().padLeft(2, '0');
  return '${dataHora.year}-$mes-$dia' 'T$hora:$minuto';
}

/// Converte DateTime em `YYYY-MM-DD`.
String formatarData(DateTime data) {
  final dia = data.day.toString().padLeft(2, '0');
  final mes = data.month.toString().padLeft(2, '0');
  return '${data.year}-$mes-$dia';
}

class AgendamentosRepo {
  AgendamentosRepo(this.db, {DateTime Function()? agora})
      : _agora = agora ?? DateTime.now;

  final Database db;
  final DateTime Function() _agora;

  Future<int> criar(Agendamento agendamento) async {
    if (await horarioOcupado(
      agendamento.pacienteId,
      DateTime.parse(agendamento.dataHora),
    )) {
      throw const ConflitoHorarioError();
    }
    return db.insert('agendamentos', agendamento.toMap());
  }

  Future<bool> horarioOcupado(int pacienteId, DateTime dataHora) async {
    final linhas = await db.query(
      'agendamentos',
      where: 'paciente_id = ? AND data_hora = ?',
      whereArgs: [pacienteId, formatarDataHora(dataHora)],
    );
    return linhas.isNotEmpty;
  }

  Future<List<Agendamento>> listarPorData(DateTime dia) async {
    final linhas = await db.query(
      'agendamentos',
      where: 'data_hora LIKE ?',
      whereArgs: ['${formatarData(dia)}%'],
      orderBy: 'data_hora ASC',
    );
    return linhas.map(Agendamento.fromMap).toList();
  }

  Future<List<Agendamento>> listarProximos() async {
    final linhas = await db.query(
      'agendamentos',
      where: 'data_hora >= ?',
      whereArgs: [formatarData(_agora())],
      orderBy: 'data_hora ASC',
    );
    return linhas.map(Agendamento.fromMap).toList();
  }

  Future<List<Agendamento>> listarPorPaciente(int pacienteId) async {
    final linhas = await db.query(
      'agendamentos',
      where: 'paciente_id = ?',
      whereArgs: [pacienteId],
      orderBy: 'data_hora ASC',
    );
    return linhas.map(Agendamento.fromMap).toList();
  }

  Future<void> excluir(int id) async {
    await db.delete('agendamentos', where: 'id = ?', whereArgs: [id]);
  }
}
