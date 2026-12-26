/// Kitaplık ve belge listelerinde kullanılan Türkçe tarih biçimi.
library;

import 'package:x_notebook/core/ui_text.dart';

const List<String> _months = <String>[
  'Oca',
  'Şub',
  'Mar',
  'Nis',
  'May',
  'Haz',
  'Tem',
  'Ağu',
  'Eyl',
  'Eki',
  'Kas',
  'Ara',
];

/// `23 Ara 2026 / ÖS 10:41` biçiminde yerel saat damgası üretir.
String formatTurkishTimestamp(int epochMs) {
  final DateTime t = DateTime.fromMillisecondsSinceEpoch(epochMs);
  if (isEnglish) return _englishDate(t, true);
  final String period = t.hour < 12 ? 'ÖÖ' : 'ÖS';
  final int hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final String minute = t.minute.toString().padLeft(2, '0');
  return '${t.day} ${_months[t.month - 1]} ${t.year} / $period $hour12:$minute';
}

/// Yalnızca gün ve saat: `23 Ara 2026 / 10:41`.
String formatTurkishDateOnly(int epochMs) {
  final DateTime t = DateTime.fromMillisecondsSinceEpoch(epochMs);
  final String minute = t.minute.toString().padLeft(2, '0');
  if (isEnglish) return _englishDate(t, false);
  return '${t.day} ${_months[t.month - 1]} ${t.year} / ${t.hour}:$minute';
}

String _englishDate(DateTime t, bool twelveHour) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hour = twelveHour ? (t.hour + 11) % 12 + 1 : t.hour;
  final suffix = twelveHour ? (t.hour < 12 ? ' AM' : ' PM') : '';
  return '${months[t.month - 1]} ${t.day}, ${t.year} / $hour:${t.minute.toString().padLeft(2, '0')}$suffix';
}
