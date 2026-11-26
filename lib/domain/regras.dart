/// Regras puras do app Clínica: conversão de preço, validade e validações.
///
/// Nada aqui depende de banco, Flutter ou `BuildContext`, para poder ser
/// testado direto e para que os repositórios possam reexecutar as mesmas
/// regras (dupla barreira).
library;

import 'modelos.dart';

/// Converte texto digitado em centavos.
///
/// Aceita `12,50`, `1.234,56`, `12,5` (vira 12,50) e `12` (vira 12,00).
/// O ponto só vale como separador de milhar, com grupos de exatamente três
/// dígitos — por isso `12.5` é recusado em vez de virar 12,50 ou 125.
/// Retorna `null` quando o texto não é um preço válido.
int? parsePrecoCentavos(String texto) {
  var t = texto.replaceAll('R\$', '').replaceAll(RegExp(r'\s'), '');
  if (t.isEmpty || t.startsWith('-')) return null;
  if (!RegExp(r'^[0-9.,]+$').hasMatch(t)) return null;

  final partes = t.split(',');
  if (partes.length > 2) return null;

  var inteiroTexto = partes[0];
  var centavosTexto = partes.length == 2 ? partes[1] : '';
  if (centavosTexto.length > 2) return null;

  final grupos = inteiroTexto.split('.');
  if (grupos.length > 1) {
    if (grupos.first.isEmpty || grupos.first.length > 3) return null;
    for (final grupo in grupos.skip(1)) {
      if (grupo.length != 3) return null;
    }
  }

  final inteiros = int.tryParse(grupos.join());
  if (inteiros == null) return null;

  final centavos = centavosTexto.isEmpty
      ? 0
      : int.tryParse(centavosTexto.padRight(2, '0'));
  if (centavos == null) return null;

  return inteiros * 100 + centavos;
}

/// Formata centavos como `R$ 1.234,56`.
String formatarPreco(int centavos) {
  final negativo = centavos < 0;
  final absoluto = centavos.abs();
  final inteiros = (absoluto ~/ 100).toString();
  final resto = (absoluto % 100).toString().padLeft(2, '0');

  final buffer = StringBuffer();
  for (var i = 0; i < inteiros.length; i++) {
    if (i > 0 && (inteiros.length - i) % 3 == 0) buffer.write('.');
    buffer.write(inteiros[i]);
  }

  return '${negativo ? '-' : ''}R\$ $buffer,$resto';
}

DateTime _somenteData(DateTime d) => DateTime(d.year, d.month, d.day);

/// Verdadeiro quando a validade é anterior a [hoje]. Vencer hoje ainda vale.
bool produtoVencido(String validade, DateTime hoje) {
  final vencimento = DateTime.tryParse(validade);
  if (vencimento == null) return false;
  return _somenteData(vencimento).isBefore(_somenteData(hoje));
}

/// Valida o vínculo de um produto a um paciente.
///
/// Retorna `null` quando permitido, ou a mensagem exata da recusa.
String? validarAplicacao({
  required Produto produto,
  required DateTime data,
  required DateTime hoje,
}) {
  if (produtoVencido(produto.validade, hoje)) {
    return 'Produto vencido — não pode ser vinculado.';
  }
  final vencimento = DateTime.tryParse(produto.validade);
  if (vencimento != null && _somenteData(data).isAfter(_somenteData(vencimento))) {
    return 'Produto vence antes da data da aplicação.';
  }
  if (_somenteData(data).isAfter(_somenteData(hoje))) {
    return 'Data da aplicação não pode ser futura.';
  }
  return null;
}
