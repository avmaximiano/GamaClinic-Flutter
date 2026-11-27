/// Modelos de domínio do app Clínica.
///
/// As chaves de [toMap] e [fromMap] são exatamente as colunas do schema v2
/// definido em `lib/data/db.dart`.
library;

class Paciente {
  const Paciente({
    this.id,
    required this.nome,
    this.telefone,
    this.nascimento,
    this.observacoes,
    required this.criadoEm,
  });

  final int? id;
  final String nome;
  final String? telefone;
  final String? nascimento;
  final String? observacoes;
  final String criadoEm;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'nome': nome,
        'telefone': telefone,
        'nascimento': nascimento,
        'observacoes': observacoes,
        'criado_em': criadoEm,
      };

  factory Paciente.fromMap(Map<String, Object?> map) => Paciente(
        id: map['id'] as int?,
        nome: map['nome'] as String,
        telefone: map['telefone'] as String?,
        nascimento: map['nascimento'] as String?,
        observacoes: map['observacoes'] as String?,
        criadoEm: map['criado_em'] as String,
      );
}

class Produto {
  const Produto({
    this.id,
    this.quantidadeEmEstoque = 0,
    required this.nome,
    required this.lote,
    required this.validade,
    required this.precoCentavos,
    required this.criadoEm,
  });

  final int? id;
  final int quantidadeEmEstoque;
  final String nome;
  final String lote;
  final String validade;
  final int precoCentavos;
  final String criadoEm;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'quantidade_em_estoque': quantidadeEmEstoque,
        'nome': nome,
        'lote': lote,
        'validade': validade,
        'preco_centavos': precoCentavos,
        'criado_em': criadoEm,
      };

  factory Produto.fromMap(Map<String, Object?> map) => Produto(
        id: map['id'] as int?,
        quantidadeEmEstoque: map['quantidade_em_estoque'] as int? ?? 0,
        nome: map['nome'] as String,
        lote: map['lote'] as String,
        validade: map['validade'] as String,
        precoCentavos: map['preco_centavos'] as int,
        criadoEm: map['criado_em'] as String,
      );
}

class Agendamento {
  const Agendamento({
    this.id,
    required this.pacienteId,
    required this.dataHora,
    this.observacoes,
    required this.criadoEm,
  });

  final int? id;
  final int pacienteId;
  final String dataHora;
  final String? observacoes;
  final String criadoEm;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'paciente_id': pacienteId,
        'data_hora': dataHora,
        'observacoes': observacoes,
        'criado_em': criadoEm,
      };

  factory Agendamento.fromMap(Map<String, Object?> map) => Agendamento(
        id: map['id'] as int?,
        pacienteId: map['paciente_id'] as int,
        dataHora: map['data_hora'] as String,
        observacoes: map['observacoes'] as String?,
        criadoEm: map['criado_em'] as String,
      );
}

/// Registro de aplicação/uso de um produto em um paciente.
class Aplicacao {
  const Aplicacao({
    this.id,
    this.quantidade = 1,
    required this.pacienteId,
    required this.produtoId,
    required this.data,
    this.observacoes,
    required this.criadoEm,
  });

  final int? id;
  final int quantidade;
  final int pacienteId;
  final int produtoId;
  final String data;
  final String? observacoes;
  final String criadoEm;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'quantidade': quantidade,
        'paciente_id': pacienteId,
        'produto_id': produtoId,
        'data': data,
        'observacoes': observacoes,
        'criado_em': criadoEm,
      };

  factory Aplicacao.fromMap(Map<String, Object?> map) => Aplicacao(
        id: map['id'] as int?,
        quantidade: map['quantidade'] as int? ?? 1,
        pacienteId: map['paciente_id'] as int,
        produtoId: map['produto_id'] as int,
        data: map['data'] as String,
        observacoes: map['observacoes'] as String?,
        criadoEm: map['criado_em'] as String,
      );
}
