const List<String> _spanishMonths = <String>[
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// Formats [date] as a Spanish long date (e.g., `7 de diciembre de 2026`).
String formatSpanishLongDate(DateTime date) {
  final month = _spanishMonths[date.month - 1];
  return '${date.day} de $month de ${date.year}';
}

/// Formats the privacy policy updated subtitle using [buildDate] when available,
/// falling back to [appVersion] otherwise.
String privacyUpdatedLabel({
  required DateTime? buildDate,
  required String appVersion,
}) {
  if (buildDate != null) {
    return 'Actualizada el ${formatSpanishLongDate(buildDate)}';
  }
  return 'Actualizada en la versión $appVersion';
}
