import 'package:flutter/material.dart';

import '../../data/agendamentos_repo.dart';
import '../../data/aplicacoes_repo.dart';
import '../../data/produtos_repo.dart';
import '../../domain/modelos.dart';
import '../widgets/formatos.dart';

/// Detalhe do paciente: identificação, agendamentos e aplicações registradas.
///
/// A edição e o vínculo de produto chegam por callback porque cada rota é
/// registrada pela tarefa que a cria; sem callback o botão avisa que a tela
/// ainda não existe em vez de quebrar a navegação.
class PacienteDetalhePage extends StatefulWidget {
  const PacienteDetalhePage({
    super.key,
    required this.paciente,
    required this.agendamentosRepo,
    required this.aplicacoesRepo,
    required this.produtosRepo,
    this.aoEditar,
    this.aoVincular,
  });

  final Paciente paciente;
  final AgendamentosRepo agendamentosRepo;
  final AplicacoesRepo aplicacoesRepo;
  final ProdutosRepo produtosRepo;

  /// Abre a edição e devolve o paciente atualizado, ou `null` se nada mudou.
  final Future<Paciente?> Function()? aoEditar;
  final Future<void> Function()? aoVincular;

  @override
  State<PacienteDetalhePage> createState() => _PacienteDetalhePageState();
}

class _PacienteDetalhePageState extends State<PacienteDetalhePage> {
  late Paciente _paciente;
  late Future<_Historico> _historico;

  @override
  void initState() {
    super.initState();
    _paciente = widget.paciente;
    _historico = _carregar();
  }

  Future<_Historico> _carregar() async {
    final id = _paciente.id;
    if (id == null) {
      return const _Historico(
        agendamentos: [],
        aplicacoes: [],
        produtos: {},
      );
    }

    final agendamentos = await widget.agendamentosRepo.listarPorPaciente(id);
    final aplicacoes = await widget.aplicacoesRepo.listarPorPaciente(id);
    final produtos = <int, Produto>{
      for (final produto in await widget.produtosRepo.listar())
        if (produto.id != null) produto.id!: produto,
    };

    return _Historico(
      agendamentos: agendamentos,
      aplicacoes: aplicacoes,
      produtos: produtos,
    );
  }

  Future<void> _editar() async {
    final aoEditar = widget.aoEditar;
    if (aoEditar == null) return;

    final atualizado = await aoEditar();
    if (!mounted || atualizado == null) return;

    setState(() {
      _paciente = atualizado;
      _historico = _carregar();
    });
  }

  Future<void> _vincular() async {
    final aoVincular = widget.aoVincular;
    if (aoVincular != null) {
      await aoVincular();
      if (!mounted) return;
      setState(() {
        _historico = _carregar();
      });
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tela em construção.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final paciente = _paciente;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Paciente'),
        actions: [
          if (widget.aoEditar != null)
            IconButton(
              tooltip: 'Editar',
              icon: const Icon(Icons.edit_outlined),
              onPressed: _editar,
            ),
        ],
      ),
      body: FutureBuilder<_Historico>(
        future: _historico,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final historico = snapshot.data ??
              const _Historico(agendamentos: [], aplicacoes: [], produtos: {});
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _Identificacao(paciente: paciente),
              const SizedBox(height: 16),
              _Secao(
                titulo: 'Agendamentos',
                vazio: 'Nenhum agendamento registrado.',
                itens: [
                  for (final agendamento in historico.agendamentos)
                    ListTile(
                      key: Key('agendamento-${agendamento.id}'),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event_outlined),
                      title: Text(formatarDataHoraBr(agendamento.dataHora)),
                      subtitle: agendamento.observacoes == null
                          ? null
                          : Text(agendamento.observacoes!),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              _Secao(
                titulo: 'Aplicações',
                vazio: 'Nenhum produto aplicado.',
                itens: [
                  for (final aplicacao in historico.aplicacoes)
                    _ItemAplicacao(
                      aplicacao: aplicacao,
                      produto: historico.produtos[aplicacao.produtoId],
                    ),
                ],
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _vincular,
        icon: const Icon(Icons.medication_outlined),
        label: const Text('Vincular produto'),
      ),
    );
  }
}

class _Historico {
  const _Historico({
    required this.agendamentos,
    required this.aplicacoes,
    required this.produtos,
  });

  final List<Agendamento> agendamentos;
  final List<Aplicacao> aplicacoes;
  final Map<int, Produto> produtos;
}

class _Identificacao extends StatelessWidget {
  const _Identificacao({required this.paciente});

  final Paciente paciente;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(paciente.nome, style: textos.titleLarge),
            const SizedBox(height: 4),
            Text(
              paciente.telefone ?? 'sem telefone',
              style: textos.bodyMedium,
            ),
            if (paciente.nascimento != null) ...[
              const SizedBox(height: 4),
              Text(
                'Nascimento: ${formatarDataBr(paciente.nascimento)}',
                style: textos.bodyMedium,
              ),
            ],
            if (paciente.observacoes != null) ...[
              const SizedBox(height: 8),
              Text(paciente.observacoes!, style: textos.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}

class _Secao extends StatelessWidget {
  const _Secao({
    required this.titulo,
    required this.vazio,
    required this.itens,
  });

  final String titulo;
  final String vazio;
  final List<Widget> itens;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        if (itens.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              vazio,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          ...itens,
      ],
    );
  }
}

class _ItemAplicacao extends StatelessWidget {
  const _ItemAplicacao({required this.aplicacao, required this.produto});

  final Aplicacao aplicacao;
  final Produto? produto;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: Key('aplicacao-${aplicacao.id}'),
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.medication_outlined),
      title: Text(produto?.nome ?? 'Produto #${aplicacao.produtoId}'),
      subtitle: Text('Lote ${produto?.lote ?? "—"} — ${aplicacao.quantidade} un.'),
      trailing: Text(formatarDataBr(aplicacao.data)),
    );
  }
}
