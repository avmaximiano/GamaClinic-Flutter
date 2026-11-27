import 'package:flutter/foundation.dart';

import '../../data/agendamentos_repo.dart';
import '../../data/pacientes_repo.dart';
import '../../domain/modelos.dart';

class AgendaHojeController extends ChangeNotifier {
  AgendaHojeController(this.agendamentosRepo, this.pacientesRepo,
      {DateTime Function()? agora})
      : agora = agora ?? DateTime.now;

  final AgendamentosRepo agendamentosRepo;
  final PacientesRepo pacientesRepo;
  final DateTime Function() agora;

  List<Agendamento> agendamentos = const [];
  List<Paciente> pacientes = const [];
  bool carregando = true;
  bool _descartado = false;

  Future<void> carregar() async {
    agendamentos = await agendamentosRepo.listarPorData(agora());
    agendamentos.sort((a, b) => a.dataHora.compareTo(b.dataHora));
    pacientes = await pacientesRepo.listar();
    carregando = false;
    if (!_descartado) notifyListeners();
  }

  Paciente? pacienteDe(int id) {
    for (final paciente in pacientes) {
      if (paciente.id == id) return paciente;
    }
    return null;
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}
