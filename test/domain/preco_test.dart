import 'package:flutter_test/flutter_test.dart';
import 'package:clinica_app/domain/regras.dart';

void main() {
  group('parsePrecoCentavos', () {
    test('aceita vírgula com duas casas', () {
      expect(parsePrecoCentavos('12,50'), 1250);
      expect(parsePrecoCentavos('0,99'), 99);
    });

    test('aceita ponto de milhar com vírgula decimal', () {
      expect(parsePrecoCentavos('1.234,56'), 123456);
    });

    test('uma casa decimal é completada com zero', () {
      expect(parsePrecoCentavos('12,5'), 1250);
    });

    test('sem decimal vira reais inteiros', () {
      expect(parsePrecoCentavos('12'), 1200);
    });

    test('ignora símbolo e espaços', () {
      expect(parsePrecoCentavos(' R\$ 12,50 '), 1250);
    });

    test('ponto solto não é separador decimal', () {
      expect(parsePrecoCentavos('12.5'), isNull);
    });

    test('lixo retorna null', () {
      expect(parsePrecoCentavos('abc'), isNull);
      expect(parsePrecoCentavos(''), isNull);
      expect(parsePrecoCentavos('-3,00'), isNull);
    });
  });

  group('formatarPreco', () {
    test('formata centavos em reais', () {
      expect(formatarPreco(1250), 'R\$ 12,50');
      expect(formatarPreco(123456), 'R\$ 1.234,56');
      expect(formatarPreco(0), 'R\$ 0,00');
    });
  });
}
