import 'package:flutter_test/flutter_test.dart';
import 'package:clinica_app/domain/regras.dart';

void main() {
  test('parseQuantidade aceita inteiros e espaços externos', () {
    expect(parseQuantidade('0'), 0);
    expect(parseQuantidade('12'), 12);
    expect(parseQuantidade(' 7 '), 7);
  });
  test('parseQuantidade recusa formatos inválidos', () {
    for (final texto in ['', '-1', '+1', '1,5', '1.5', 'abc', '1 2']) {
      expect(parseQuantidade(texto), isNull);
    }
  });
  test('quantidade mínima é 1', () {
    expect(validarQuantidadeEstoque(quantidade: 0, saldo: 5),
        'A quantidade deve ser pelo menos 1.');
  });
  test('estoque insuficiente informa singular e plural', () {
    expect(validarQuantidadeEstoque(quantidade: 2, saldo: 1),
        'Estoque insuficiente: resta 1 unidade.');
    expect(validarQuantidadeEstoque(quantidade: 4, saldo: 3),
        'Estoque insuficiente: restam 3 unidades.');
  });
  test('quantidade igual ao saldo é permitida', () {
    expect(validarQuantidadeEstoque(quantidade: 3, saldo: 3), isNull);
  });
}
