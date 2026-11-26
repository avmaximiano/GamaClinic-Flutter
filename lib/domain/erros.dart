/// Erros de domínio que a UI sabe traduzir em mensagem.

/// Lançado quando a exclusão é barrada por histórico dependente.
class DependenciaExistenteError implements Exception {
  const DependenciaExistenteError([
    this.mensagem = 'Registro possui histórico e não pode ser excluído.',
  ]);

  final String mensagem;

  @override
  String toString() => mensagem;
}
