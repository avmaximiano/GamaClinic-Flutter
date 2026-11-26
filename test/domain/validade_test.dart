import 'package:flutter_test/flutter_test.dart';
import 'package:clinica_app/domain/modelos.dart';
import 'package:clinica_app/domain/regras.dart';

void main() {
  final hoje = DateTime(2026, 11, 26);
  const criado = '2026-11-01T00:00:00';

  group('produtoVencido', () {
    test('validade anterior a hoje está vencida', () {
      expect(produtoVencido('2026-11-25', hoje), isTrue);
    });

    test('vencer hoje ainda vale', () {
      expect(produtoVencido('2026-11-26', hoje), isFalse);
    });

    test('validade futura não está vencida', () {
      expect(produtoVencido('2026-11-27', hoje), isFalse);
    });
  });

  group('validarAplicacao', () {
    final valido = Produto(
      nome: 'X',
      lote: 'L',
      validade: '2026-12-01',
      precoCentavos: 100,
      criadoEm: criado,
    );
    final vencido = Produto(
      nome: 'Y',
      lote: 'L',
      validade: '2026-11-25',
      precoCentavos: 100,
      criadoEm: criado,
    );

    test('aceita produto válido aplicado hoje', () {
      expect(validarAplicacao(produto: valido, data: hoje, hoje: hoje), isNull);
    });

    test('recusa produto vencido mesmo com data retroativa válida', () {
      expect(
        validarAplicacao(
          produto: vencido,
          data: DateTime(2026, 11, 20),
          hoje: hoje,
        ),
        'Produto vencido — não pode ser vinculado.',
      );
    });

    test('recusa data futura', () {
      expect(
        validarAplicacao(
          produto: valido,
          data: DateTime(2026, 11, 27),
          hoje: hoje,
        ),
        'Data da aplicação não pode ser futura.',
      );
    });

    test('recusa data posterior à validade do produto', () {
      expect(
        validarAplicacao(
          produto: valido,
          data: DateTime(2026, 12, 2),
          hoje: hoje,
        ),
        'Produto vence antes da data da aplicação.',
      );
    });
  });
}
