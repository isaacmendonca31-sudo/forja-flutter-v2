// Números e datas em pt-BR, sem depender de pacotes.

String _two(int n) => n.toString().padLeft(2, '0');

/// 42.5 -> "42,5"; 12500 -> "12.500".
String fmtNum(num value, [int maxDecimals = 2]) {
  var text = value.toStringAsFixed(maxDecimals);
  if (text.contains('.')) {
    text = text.replaceFirst(RegExp(r'0+$'), '');
    text = text.replaceFirst(RegExp(r'\.$'), '');
  }
  final parts = text.split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]}.',
  );
  return parts.length > 1 ? '$whole,${parts[1]}' : whole;
}

/// Aceita "42,5" ou "42.5". Nulo quando inválido.
double? parseDecimal(String text) {
  final s = text.trim();
  if (!RegExp(r'^\d{1,4}([.,]\d{1,2})?$').hasMatch(s)) return null;
  return double.parse(s.replaceFirst(',', '.'));
}

String isoDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// "2026-12-10" -> "10/12".
String fmtDate(String iso) {
  final p = iso.split('-');
  return p.length == 3 ? '${p[2]}/${p[1]}' : iso;
}

const _weekdays = [
  'segunda-feira', 'terça-feira', 'quarta-feira', 'quinta-feira',
  'sexta-feira', 'sábado', 'domingo', //
];
const _months = [
  'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho',
  'agosto', 'setembro', 'outubro', 'novembro', 'dezembro', //
];

/// "quinta-feira, 10 de dezembro".
String fmtDateLong(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${d.day} de ${_months[d.month - 1]}';

/// "2026-12-10" -> "dezembro de 2026".
String fmtMonth(String iso) {
  final p = iso.split('-');
  if (p.length != 3) return iso;
  final month = (int.tryParse(p[1]) ?? 1).clamp(1, 12);
  return '${_months[month - 1]} de ${p[0]}';
}

String greeting(int hour) => hour < 5
    ? 'Boa madrugada'
    : hour < 12
        ? 'Bom dia'
        : hour < 18
            ? 'Boa tarde'
            : 'Boa noite';

String fmtClock(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  return '${s ~/ 60}:${_two(s % 60)}';
}

String fmtDuration(int minutes) {
  if (minutes <= 0) return '—';
  if (minutes < 60) return '$minutes min';
  return '${minutes ~/ 60} h ${_two(minutes % 60)} min';
}
