import 'package:flutter/foundation.dart';
import '../models/ics_event.dart';

class IcsParser {
  static List<IcsEvent> parse(String rawContent) {
    final events = <IcsEvent>[];
    final lines = _unfoldLines(rawContent);
    Map<String, String>? props;
    bool inEvent = false;

    for (final line in lines) {
      if (line.isEmpty) continue;
      final ci = line.indexOf(':');
      if (ci == -1) continue;
      final fullKey = line.substring(0, ci);
      final rawValue = line.substring(ci + 1);
      final key = fullKey.split(';').first.toUpperCase();
      final value = rawValue.replaceAll(r'\n', '\n').replaceAll(r'\N', '\n').replaceAll(r'\,', ',').replaceAll(r'\;', ';');

      if (key == 'BEGIN' && value.toUpperCase() == 'VEVENT') { inEvent = true; props = {}; continue; }
      if (key == 'END' && value.toUpperCase() == 'VEVENT') {
        if (inEvent && props != null) { final e = _buildEvent(props); if (e != null) events.add(e); }
        inEvent = false; props = null; continue;
      }
      if (inEvent && props != null) {
        if (key == 'DTSTART' || key == 'DTEND') { props[fullKey.toUpperCase()] = value; } else { props[key] = value; }
      }
    }
    return events;
  }

  static List<String> _unfoldLines(String content) {
    final lines = content.split(RegExp(r'\r\n|\n|\r'));
    final result = <String>[];
    for (final line in lines) {
      if (line.isEmpty) continue;
      if ((line.startsWith(' ') || line.startsWith('\t')) && result.isNotEmpty) {
        result[result.length - 1] = result.last + line.substring(1);
      } else { result.add(line); }
    }
    return result;
  }

  static IcsEvent? _buildEvent(Map<String, String> props) {
    final startKey = props.keys.firstWhere((k) => k.startsWith('DTSTART'), orElse: () => '');
    final endKey = props.keys.firstWhere((k) => k.startsWith('DTEND'), orElse: () => '');
    final rawStart = startKey.isNotEmpty ? props[startKey] : null;
    final rawEnd = endKey.isNotEmpty ? props[endKey] : null;
    if (rawStart == null) return null;

    final dtStart = _parseDateTime(rawStart);
    if (dtStart == null) return null;
    final isAllDay = startKey.contains('VALUE=DATE');
    DateTime dtEnd;
    if (rawEnd != null) { dtEnd = _parseDateTime(rawEnd) ?? dtStart.add(const Duration(hours: 1)); }
    else { dtEnd = isAllDay ? dtStart.add(const Duration(days: 1)) : dtStart.add(const Duration(hours: 1)); }

    return IcsEvent(
      uid: props['UID'] ?? DateTime.now().microsecondsSinceEpoch.toString(),
      summary: props['SUMMARY'] ?? 'Untitled Event',
      description: props['DESCRIPTION'] ?? '',
      location: props['LOCATION'] ?? '',
      dtStart: dtStart, dtEnd: dtEnd,
      rawRrule: props['RRULE'],
    );
  }

  static DateTime? _parseDateTime(String value) {
    try {
      final c = value.replaceAll(RegExp(r'[:\-]'), '').trim();
      if (c.length == 8) return DateTime(int.parse(c.substring(0, 4)), int.parse(c.substring(4, 6)), int.parse(c.substring(6, 8)));
      if (c.length >= 15 && c.contains('T')) {
        final p = c.split('T');
        final y = int.parse(p[0].substring(0, 4)), mo = int.parse(p[0].substring(4, 6)), d = int.parse(p[0].substring(6, 8));
        final h = int.parse(p[1].substring(0, 2)), mi = int.parse(p[1].substring(2, 4)), s = int.parse(p[1].substring(4, 6));
        if (p[1].endsWith('Z')) return DateTime.utc(y, mo, d, h, mi, s).toLocal();
        return DateTime(y, mo, d, h, mi, s);
      }
    } catch (e) { debugPrint('Error parsing: $value - $e'); }
    return null;
  }
}
