import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:clinica_app/data/db.dart';
import 'package:clinica_app/data/aplicacoes_repo.dart';
import 'package:clinica_app/data/produtos_repo.dart';
import 'package:clinica_app/domain/modelos.dart';
import 'package:clinica_app/ui/vincular/vincular_controller.dart';

void main() {
  final hoje = DateTime(2026, 11, 26, 15);
  late Database db;
  late ProdutosRepo produtosRepo;
  late VincularController controller;
  late int pacienteId;
  late Produto vencido;
  late Produto valido;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    db = await abrirBanco(caminho: inMemoryDatabasePath);
    produtosRepo = ProdutosRepo(db, agora: () => hoje);
    controller = VincularController(
      produtosRepo, AplicacoesRepo(db, agora: () => hoje), agora: () => hoje,
    );
    pacienteId = await db.insert('pacientes', {
      'nome': 'Ana', 'criado_em': hoje.toIso8601String(),
    });
    for (final validade in ['2026-11-25', '2027-01-01']) {
      await produtosRepo.criar(Produto(
        nome: 'Produto $validade', lote: 'L1', validade: validade,
        precoCentavos: 1000, quantidadeEmEstoque: 10, criadoEm: hoje.toIso8601String(),
      ));
    }
    final produtos = await produtosRepo.listar();
    vencido = produtos.first;
    valido = produtos.last;
  });
  tearDown(() async {
    controller.dispose();
    await db.close();
  });

  test('salvar com produto vencido devolve a mensagem sem gravar', () async {
    expect(await controller.salvar(quantidadeTexto: '1', pacienteId: pacienteId, produto: vencido,
        data: DateTime(2026, 11, 20)),
        'Produto vencido — não pode ser vinculado.');
    expect(await db.query('aplicacoes'), isEmpty);
  });

  test('salvar válido grava com a data escolhida', () async {
    expect(await controller.salvar(quantidadeTexto: '1', pacienteId: pacienteId, produto: valido,
        data: DateTime(2026, 11, 20), observacoes: 'Aplicação clínica'), isNull);
    final linha = (await db.query('aplicacoes')).single;
    expect(linha['paciente_id'], pacienteId);
    expect(linha['produto_id'], valido.id);
    expect(linha['data'], '2026-11-20');
    expect(linha['observacoes'], 'Aplicação clínica');
  });

  test('salvar com data futura devolve a mensagem sem gravar', () async {
    expect(await controller.salvar(quantidadeTexto: '1', pacienteId: pacienteId, produto: valido,
        data: DateTime(2026, 11, 27)),
        'Data da aplicação não pode ser futura.');
    expect(await db.query('aplicacoes'), isEmpty);
  });

  test('carregar traz vencidos junto com os válidos', () async {
    await controller.carregar();
    expect(controller.produtos.map((p) => p.id), [vencido.id, valido.id]);
  });

  test('selecionar recusa vencido e permite produto que vence hoje', () async {
    await produtosRepo.atualizar(Produto(id: valido.id, nome: valido.nome,
        lote: valido.lote, validade: '2026-11-26',
        precoCentavos: valido.precoCentavos, quantidadeEmEstoque: 10, criadoEm: valido.criadoEm));
    final venceHoje = (await produtosRepo.buscarPorId(valido.id!))!;
    controller.selecionar(vencido);
    expect(controller.selecionado, isNull);
    controller.selecionar(venceHoje);
    expect(controller.selecionado, same(venceHoje));
    expect(await controller.salvar(quantidadeTexto: '1', pacienteId: pacienteId, produto: venceHoje,
        data: hoje), isNull);
  });

  test('salvar traduz recusa do repo se a validade mudou após selecionar', () async {
    await db.update('produtos', {'validade': '2026-11-25'},
        where: 'id = ?', whereArgs: [valido.id]);
    expect(await controller.salvar(quantidadeTexto: '1', pacienteId: pacienteId, produto: valido,
        data: hoje), 'Produto vencido — não pode ser vinculado.');
    expect(await db.query('aplicacoes'), isEmpty);
  });

  test('salvar propaga erro inesperado do repositório', () async {
    await db.execute('DROP TABLE aplicacoes');
    await expectLater(controller.salvar(quantidadeTexto: '1', pacienteId: pacienteId,
        produto: valido, data: hoje), throwsA(isA<DatabaseException>()));
  });

  test('carregar pendente não notifica depois de dispose', () async {
    final descartado = VincularController(produtosRepo, AplicacoesRepo(db));
    final carregamento = descartado.carregar();
    descartado.dispose();
    await expectLater(carregamento, completes);
  });
}
