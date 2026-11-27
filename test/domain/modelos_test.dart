import 'package:flutter_test/flutter_test.dart';
import 'package:clinica_app/domain/modelos.dart';

void main() {
  test('Produto faz round-trip por toMap/fromMap', () {
    final p = Produto(
      nome: 'Ácido Hialurônico',
      lote: 'L-001',
      validade: '2027-03-31',
      precoCentavos: 1250,
      criadoEm: '2026-11-26T10:00:00',
    );
    final map = p.toMap();
    expect(map.containsKey('id'), isFalse);

    final volta = Produto.fromMap({...map, 'id': 7});
    expect(volta.id, 7);
    expect(volta.nome, 'Ácido Hialurônico');
    expect(volta.lote, 'L-001');
    expect(volta.validade, '2027-03-31');
    expect(volta.precoCentavos, 1250);
    expect(volta.criadoEm, '2026-11-26T10:00:00');
  });

  test('estoque e quantidade preservam valores e toleram mapas antigos', () {
    final produto = Produto(nome: 'X', lote: 'L1', validade: '2027-01-01',
      precoCentavos: 100, criadoEm: '2026-11-27', quantidadeEmEstoque: 7);
    expect(produto.toMap()['quantidade_em_estoque'], 7);
    expect(Produto.fromMap(produto.toMap()).quantidadeEmEstoque, 7);
    final antigo = produto.toMap()..remove('quantidade_em_estoque');
    expect(Produto.fromMap(antigo).quantidadeEmEstoque, 0);
    final aplicacao = Aplicacao(pacienteId: 1, produtoId: 2,
      data: '2026-11-27', criadoEm: '2026-11-27', quantidade: 2);
    expect(aplicacao.toMap()['quantidade'], 2);
    expect(Aplicacao.fromMap(aplicacao.toMap()).quantidade, 2);
    final antiga = aplicacao.toMap()..remove('quantidade');
    expect(Aplicacao.fromMap(antiga).quantidade, 1);
  });

  test('Paciente preserva opcionais nulos', () {
    final p = Paciente(nome: 'Maria Teste', criadoEm: '2026-11-26T10:00:00');
    final volta = Paciente.fromMap(p.toMap());

    expect(volta.id, isNull);
    expect(volta.nome, 'Maria Teste');
    expect(volta.telefone, isNull);
    expect(volta.nascimento, isNull);
    expect(volta.observacoes, isNull);
  });

  test('Agendamento e Aplicacao mapeiam as chaves estrangeiras', () {
    final a = Agendamento(
      pacienteId: 3,
      dataHora: '2026-11-27T09:00',
      observacoes: 'retorno',
      criadoEm: '2026-11-26T10:00:00',
    );
    expect(a.toMap()['paciente_id'], 3);
    expect(a.toMap()['data_hora'], '2026-11-27T09:00');
    expect(a.toMap()['observacoes'], 'retorno');

    final ap = Aplicacao(
      pacienteId: 3,
      produtoId: 5,
      data: '2026-11-26',
      criadoEm: '2026-11-26T10:00:00',
    );
    expect(ap.toMap()['produto_id'], 5);
    expect(ap.toMap()['data'], '2026-11-26');

    final volta = Aplicacao.fromMap({...ap.toMap(), 'id': 9});
    expect(volta.id, 9);
    expect(volta.pacienteId, 3);
    expect(volta.produtoId, 5);
    expect(volta.data, '2026-11-26');
  });
}
