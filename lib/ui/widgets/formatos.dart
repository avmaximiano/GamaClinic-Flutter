/// Formatação de datas para exibição (sem depender de locale carregado).
library;

/// `2026-11-26` -> `26/11/2026`. Devolve o próprio texto se não for ISO.
String formatarDataBr(String? iso) {
  if (iso == null || iso.length < 10) return iso ?? '';
  final partes = iso.substring(0, 10).split('-');
  if (partes.length != 3) return iso;
  return '${partes[2]}/${partes[1]}/${partes[0]}';
}

/// `2026-11-26T09:30` -> `26/11/2026 09:30`.
String formatarDataHoraBr(String? iso) {
  if (iso == null || iso.length < 16) return formatarDataBr(iso);
  return '${formatarDataBr(iso)} ${iso.substring(11, 16)}';
}
