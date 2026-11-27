import 'package:sqflite/sqflite.dart';
import '../domain/modelos.dart';
import 'agendamentos_repo.dart';
import 'aplicacoes_repo.dart';
import 'pacientes_repo.dart';
import 'produtos_repo.dart';

/// Insere somente dados fictícios, sem alterar bancos que já têm pacientes.
Future<void> semearDemo(Database db, {DateTime Function()? agora}) async {
  await db.transaction((transacao) async {
    final banco = _BancoTransacao(transacao);
    if ((await banco.query('pacientes', columns: ['id'], limit: 1)).isNotEmpty) {
      return;
    }

    final instante = (agora ?? DateTime.now)();
    DateTime relogio() => instante;
    DateTime dia(int deslocamento) =>
        DateTime(instante.year, instante.month, instante.day + deslocamento);
    final criadoEm = formatarData(instante);
    final pacientes = PacientesRepo(banco);
    final produtos = ProdutosRepo(banco, agora: relogio);
    final agendamentos = AgendamentosRepo(banco, agora: relogio);
    final aplicacoes = AplicacoesRepo(banco, agora: relogio);

    final pacientesIds = <int>[];
    for (final dados in [
      ('Ana Exemplo Souza', '(00) 90000-0001', 30),
      ('Bruno Teste Lima', null, 35),
      ('Carla Demonstração Alves', '(00) 90000-0003', null),
      ('Diego Fictício Rocha', null, null),
      ('Elisa Amostra Dias', '(00) 90000-0005', 40),
    ]) {
      pacientesIds.add(await pacientes.criar(Paciente(
        nome: dados.$1,
        telefone: dados.$2,
        nascimento: dados.$3 == null
            ? null
            : formatarData(DateTime(instante.year - dados.$3!, 1, 1)),
        observacoes: 'Cadastro fictício para demonstração.',
        criadoEm: criadoEm,
      )));
    }

    final produtosSalvos = <Produto>[];
    for (final dados in [
      ('Toxina Botulínica 100U', 'L-1001', 180, 80000, 10),
      ('Ácido Hialurônico 1ml', 'L-1002', 90, 45000, 8),
      ('Colágeno 5ml', 'L-1003', 400, 30000, 12),
      ('Vitamina C 10ml', 'L-1004', 0, 5000, 5),
      ('Anestésico Tópico 30g', 'L-1005', -30, 3500, 6),
      ('Soro Fisiológico 500ml', 'L-1006', -120, 1500, 20),
    ]) {
      final produto = Produto(
        nome: dados.$1,
        lote: dados.$2,
        validade: formatarData(dia(dados.$3)),
        precoCentavos: dados.$4,
        quantidadeEmEstoque: dados.$5,
        criadoEm: criadoEm,
      );
      final id = await produtos.criar(produto);
      produtosSalvos.add(Produto.fromMap({...produto.toMap(), 'id': id}));
    }

    final horarios = [
      DateTime(instante.year, instante.month, instante.day, 14),
      DateTime(instante.year, instante.month, instante.day + 1, 9),
      DateTime(instante.year, instante.month, instante.day + 3, 10, 30),
    ];
    for (var i = 0; i < horarios.length; i++) {
      await agendamentos.criar(Agendamento(
        pacienteId: pacientesIds[i],
        dataHora: formatarDataHora(horarios[i]),
        observacoes: 'Agendamento fictício de demonstração.',
        criadoEm: criadoEm,
      ));
    }

    await aplicacoes.criar(
      pacienteId: pacientesIds[0],
      produto: produtosSalvos[0],
      quantidade: 2,
      data: dia(-7),
      observacoes: 'Aplicação fictícia A — demo.',
    );
    await aplicacoes.criar(
      pacienteId: pacientesIds[1],
      produto: produtosSalvos[1],
      quantidade: 1,
      data: dia(-3),
      observacoes: 'Aplicação fictícia B — demo.',
    );
  });
}

/// Transaction só implementa DatabaseExecutor, mas os repositórios recebem
/// Database. Expõe apenas as operações usadas pelo seed, sempre na transação.
class _BancoTransacao implements Database {
  _BancoTransacao(this.transacao);

  final Transaction transacao;

  // Reutiliza a transação externa: não abre transação aninhada no seed.
  @override
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action,
          {bool? exclusive}) => action(transacao);

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) =>
      transacao.insert(
        table,
        values,
        nullColumnHack: nullColumnHack,
        conflictAlgorithm: conflictAlgorithm,
      );

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) =>
      transacao.query(
        table,
        distinct: distinct,
        columns: columns,
        where: where,
        whereArgs: whereArgs,
        groupBy: groupBy,
        having: having,
        orderBy: orderBy,
        limit: limit,
        offset: offset,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
        'Operação fora do escopo do seed: ${invocation.memberName}',
      );
}
