import 'package:flutter/foundation.dart';

import '../../data/pacientes_repo.dart';
import '../../domain/erros.dart';
import '../../domain/modelos.dart';
import '../../domain/regras.dart';

/// Lista, busca e manutenção de pacientes.
class PacientesController extends ChangeNotifier {
  PacientesController(this.repo);

  final PacientesRepo repo;

  List<Paciente> lista = const [];
  String busca = '';
  bool carregando = true;

  Future<void> carregar() async {
    lista = await repo.listar(busca: busca);
    carregando = false;
    notifyListeners();
  }

  Future<void> definirBusca(String texto) async {
    busca = texto;
    await carregar();
  }

  /// Salva ou atualiza. Retorna a mensagem de erro, ou `null` em caso de êxito.
  Future<String?> salvar(Paciente paciente) async {
    final recusa = validarPaciente(nome: paciente.nome);
    if (recusa != null) return recusa;

    if (paciente.id == null) {
      await repo.criar(paciente);
    } else {
      await repo.atualizar(paciente);
    }
    await carregar();
    return null;
  }

  /// Exclui. Retorna a mensagem de recusa, ou `null` em caso de êxito.
  Future<String?> excluir(int id) async {
    try {
      await repo.excluir(id);
    } on DependenciaExistenteError catch (erro) {
      return erro.mensagem;
    }
    await carregar();
    return null;
  }
}
