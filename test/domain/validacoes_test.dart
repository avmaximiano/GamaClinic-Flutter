import 'package:flutter_test/flutter_test.dart';
import 'package:clinica_app/domain/regras.dart';

void main() {
  final hoje = DateTime(2026, 11, 26);

  group('validarPaciente', () {
    test('recusa nome em branco', () {
      expect(validarPaciente(nome: '   '), 'Informe o nome do paciente.');
    });

    test('aceita nome preenchido', () {
      expect(validarPaciente(nome: 'Ana'), isNull);
    });
  });

  group('validarProduto', () {
    test('recusa nome vazio', () {
      expect(
        validarProduto(
          nome: '',
          lote: 'L',
          validade: '2027-01-01',
          precoCentavos: 100,
        ),
        'Informe o nome do produto.',
      );
    });

    test('recusa lote em branco', () {
      expect(
        validarProduto(
          nome: 'X',
          lote: ' ',
          validade: '2027-01-01',
          precoCentavos: 100,
        ),
        'Informe o lote.',
      );
    });

    test('recusa validade fora do formato ISO', () {
      expect(
        validarProduto(
          nome: 'X',
          lote: 'L',
          validade: '31/12/2027',
          precoCentavos: 100,
        ),
        'Data de validade inválida.',
      );
    });

    test('recusa validade inexistente no calendário', () {
      expect(
        validarProduto(
          nome: 'X',
          lote: 'L',
          validade: '2027-02-30',
          precoCentavos: 100,
        ),
        'Data de validade inválida.',
      );
    });

    test('recusa preço ausente', () {
      expect(
        validarProduto(
          nome: 'X',
          lote: 'L',
          validade: '2027-01-01',
          precoCentavos: null,
        ),
        'Informe o preço.',
      );
    });

    test('aceita produto completo', () {
      expect(
        validarProduto(
          nome: 'X',
          lote: 'L',
          validade: '2027-01-01',
          precoCentavos: 100,
        ),
        isNull,
      );
    });
  });

  group('validarAgendamento', () {
    test('recusa data no passado', () {
      expect(
        validarAgendamento(
          dataHora: DateTime(2026, 11, 25, 9),
          horarioOcupado: false,
          hoje: hoje,
        ),
        'Agendamento não pode ser no passado.',
      );
    });

    test('recusa horário já ocupado para o mesmo paciente', () {
      expect(
        validarAgendamento(
          dataHora: DateTime(2026, 11, 26, 9),
          horarioOcupado: true,
          hoje: hoje,
        ),
        'Já existe agendamento nesse horário para este paciente.',
      );
    });

    test('aceita hoje em horário livre', () {
      expect(
        validarAgendamento(
          dataHora: DateTime(2026, 11, 26, 9),
          horarioOcupado: false,
          hoje: hoje,
        ),
        isNull,
      );
    });
  });
}
