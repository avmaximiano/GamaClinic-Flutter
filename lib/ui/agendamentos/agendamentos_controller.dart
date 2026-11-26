import 'package:flutter/foundation.dart';

import '../../data/agendamentos_repo.dart';
import '../../data/pacientes_repo.dart';
import '../../domain/erros.dart';
import '../../domain/modelos.dart';
import '../../domain/regras.dart';

class AgendamentosController extends ChangeNotifier {
  AgendamentosController(this.repo, this.pacientesRepo, {DateTime Function()? agora})
      : agora = agora ?? DateTime.now;

  final AgendamentosRepo repo;
  final PacientesRepo pacientesRepo;
  final DateTime Function() agora;

  Map<String, List<Agendamento>> porDia = {};
  List<Paciente> pacientes = const [];
  bool carregando = true;
  bool _descartado = false;

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }

  Future<void> carregar() async {
    final agendamentos = await repo.listarProximos();
    pacientes = await pacientesRepo.listar();
    agendamentos.sort((a, b) => a.dataHora.compareTo(b.dataHora));
    final grupos = <String, List<Agendamento>>{};
    for (final agendamento in agendamentos) {
      final dia = agendamento.dataHora.substring(0, 10);
      (grupos[dia] ??= []).add(agendamento);
    }
    porDia = grupos;
    carregando = false;
    if (!_descartado) notifyListeners();
  }

  Future<String?> salvar(int pacienteId, DateTime dataHora) async {
    final recusa = validarAgendamento(
      dataHora: dataHora,
      horarioOcupado: false,
      hoje: agora(),
    );
    if (recusa != null) return recusa;
    try {
      await repo.criar(Agendamento(
        pacienteId: pacienteId,
        dataHora: formatarDataHora(dataHora),
        criadoEm: agora().toIso8601String(),
      ));
    } on ConflitoHorarioError catch (erro) {
      return erro.mensagem;
    }
    await carregar();
    return null;
  }
}
