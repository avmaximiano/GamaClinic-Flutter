/// Erros de domínio que a UI sabe traduzir em mensagem.
library;

class EstoqueInsuficienteError implements Exception {
  const EstoqueInsuficienteError(this.mensagem);

  final String mensagem;

  @override
  String toString() => mensagem;
}

/// Lançado quando a exclusão é barrada por histórico dependente.
class DependenciaExistenteError implements Exception {
  const DependenciaExistenteError([
    this.mensagem = 'Registro possui histórico e não pode ser excluído.',
  ]);

  final String mensagem;

  @override
  String toString() => mensagem;
}

/// Lançado quando já existe agendamento no mesmo horário para o paciente.
class ConflitoHorarioError implements Exception {
  const ConflitoHorarioError([
    this.mensagem = 'Já existe agendamento nesse horário para este paciente.',
  ]);

  final String mensagem;

  @override
  String toString() => mensagem;
}

/// Lançado quando se tenta vincular um produto vencido a um paciente.
class ProdutoVencidoError implements Exception {
  const ProdutoVencidoError([
    this.mensagem = 'Produto vencido — não pode ser vinculado.',
  ]);

  final String mensagem;

  @override
  String toString() => mensagem;
}
