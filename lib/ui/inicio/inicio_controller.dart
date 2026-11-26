import 'package:flutter/foundation.dart';

import '../../data/agendamentos_repo.dart';
import '../../data/pacientes_repo.dart';
import '../../data/produtos_repo.dart';

/// Contadores da tela inicial.
class InicioController extends ChangeNotifier {
  InicioController({
    required this.pacientesRepo,
    required this.agendamentosRepo,
    required this.produtosRepo,
    DateTime Function()? agora,
  }) : _agora = agora ?? DateTime.now;

  final PacientesRepo pacientesRepo;
  final AgendamentosRepo agendamentosRepo;
  final ProdutosRepo produtosRepo;
  final DateTime Function() _agora;

  int pacientes = 0;
  int agendamentosHoje = 0;
  int produtosVencidos = 0;
  bool carregando = true;

  Future<void> carregar() async {
    pacientes = (await pacientesRepo.listar()).length;
    agendamentosHoje = (await agendamentosRepo.listarPorData(_agora())).length;
    produtosVencidos =
        produtosRepo.contarVencidos(await produtosRepo.listar());
    carregando = false;
    notifyListeners();
  }
}
