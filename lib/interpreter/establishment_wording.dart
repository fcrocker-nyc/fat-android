// Establishment number wording (Appendix F, screen F.1).
//
// Mirrors iOS EstablishmentWording.swift; identical strings.

class EstablishmentWording {
  EstablishmentWording._();

  /// Shown next to every establishment number.
  static const String whatTheNumberMeans =
      'Identifies the plant that produced this package. That may be a further-processing '
      'or packing plant, not the slaughter plant.';

  /// The link to plant records.
  static const String recordsLink = 'Public records FAT has matched to this plant';

  static const String refreshUnknown =
      'Data last refreshed: date not available for this record';

  static String refreshedLine(String? date) =>
      (date == null || date.isEmpty) ? refreshUnknown : 'Data last refreshed: $date';

  static const List<String> _dateKeys = [
    'data_refreshed', 'last_refreshed', 'last_updated', 'updated', 'generated_date', 'generated', 'as_of',
  ];

  /// The refresh date of a plant record: a date field in the record when it
  /// has one, otherwise the record file's HTTP Last-Modified date.
  static String? refreshDate({
    required Map<String, dynamic> json,
    String? lastModifiedHeader,
  }) {
    final meta = json['meta'];
    final containers = <Map<dynamic, dynamic>>[json, if (meta is Map) meta];
    for (final c in containers) {
      for (final k in _dateKeys) {
        final raw = c[k];
        if (raw is String) {
          final d = displayDateFromIsoPrefix(raw);
          if (d != null) return d;
        }
      }
    }
    if (lastModifiedHeader != null) return displayDateFromHttpDate(lastModifiedHeader);
    return null;
  }

  static const List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December',
  ];
  static const List<String> _monthAbbr = [
    'jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec',
  ];

  static String? _format(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    // Reject impossible dates (Feb 30) the way a strict parser would.
    final d = DateTime.utc(year, month, day);
    if (d.month != month || d.day != day) return null;
    return '${_months[month - 1]} $day, $year';
  }

  static final RegExp _iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})');

  /// "2026-12-08…" → "December 8, 2026"
  static String? displayDateFromIsoPrefix(String raw) {
    final m = _iso.firstMatch(raw);
    if (m == null) return null;
    return _format(int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!));
  }

  static final RegExp _http = RegExp(
      r'^[A-Za-z]{3},\s+(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})\s+\d{2}:\d{2}:\d{2}\s+\S+$');

  /// "Tue, 08 Dec 2026 16:53:29 GMT" → "December 8, 2026"
  static String? displayDateFromHttpDate(String raw) {
    final m = _http.firstMatch(raw.trim());
    if (m == null) return null;
    final month = _monthAbbr.indexOf(m.group(2)!.toLowerCase()) + 1;
    if (month == 0) return null;
    return _format(int.parse(m.group(3)!), month, int.parse(m.group(1)!));
  }
}
