import 'package:intl/intl.dart';

class IcsEvent {
  final String uid;
  final String summary;
  final String description;
  final DateTime dtStart;
  final DateTime dtEnd;
  final String location;
  final String? rawRrule;

  final bool _hasRrule;
  final DateTime? _untilDate;
  final int _interval;
  final bool _isDaily;
  final bool _isWeekly;
  final bool _isMonthly;
  final bool _isYearly;
  final DateTime _startDayOnly;
  final DateTime _endDayOnly;

  IcsEvent({
    required this.uid,
    required this.summary,
    required this.description,
    required this.dtStart,
    required this.dtEnd,
    required this.location,
    this.rawRrule,
  }) : 
    _startDayOnly = DateTime(dtStart.year, dtStart.month, dtStart.day),
    _endDayOnly = DateTime(dtEnd.year, dtEnd.month, dtEnd.day),
    _hasRrule = rawRrule != null,
    _untilDate = _parseUntil(rawRrule),
    _interval = _parseInterval(rawRrule),
    _isDaily = rawRrule?.contains('FREQ=DAILY') ?? false,
    _isWeekly = rawRrule?.contains('FREQ=WEEKLY') ?? false,
    _isMonthly = rawRrule?.contains('FREQ=MONTHLY') ?? false,
    _isYearly = rawRrule?.contains('FREQ=YEARLY') ?? false;

  static DateTime? _parseUntil(String? rrule) {
    if (rrule == null || !rrule.contains('UNTIL=')) return null;
    final m = RegExp(r'UNTIL=([^;]+)').firstMatch(rrule);
    if (m != null) {
      final c = m.group(1)!.replaceAll(RegExp(r'[:\-]'), '');
      if (c.length >= 8) return DateTime(int.parse(c.substring(0, 4)), int.parse(c.substring(4, 6)), int.parse(c.substring(6, 8)));
    }
    return null;
  }

  static int _parseInterval(String? rrule) {
    if (rrule == null) return 1;
    final im = RegExp(r'INTERVAL=(\d+)').firstMatch(rrule);
    if (im != null) return int.tryParse(im.group(1)!) ?? 1;
    return 1;
  }

  bool occursOn(DateTime date) {
    final target = DateTime(date.year, date.month, date.day);

    if (target.isAtSameMomentAs(_startDayOnly)) return true;
    if (target.isAfter(_startDayOnly) && target.isBefore(_endDayOnly.add(const Duration(days: 1)))) return true;

    if (_hasRrule) {
      if (target.isBefore(_startDayOnly)) return false;

      if (_untilDate != null && target.isAfter(_untilDate!)) return false;

      if (_isDaily) {
        final d = target.difference(_startDayOnly).inDays;
        return d >= 0 && (d % _interval == 0);
      }
      if (_isWeekly) {
        final d = target.difference(_startDayOnly).inDays;
        if (d < 0) return false;
        return target.weekday == _startDayOnly.weekday && ((d ~/ 7) % _interval == 0);
      }
      if (_isMonthly) {
        final md = (target.year - _startDayOnly.year) * 12 + (target.month - _startDayOnly.month);
        if (md < 0) return false;
        return target.day == _startDayOnly.day && (md % _interval == 0);
      }
      if (_isYearly) {
        final yd = target.year - _startDayOnly.year;
        if (yd < 0) return false;
        return target.month == _startDayOnly.month && target.day == _startDayOnly.day && (yd % _interval == 0);
      }
    }
    return false;
  }

  String get formattedTimeRange {
    final dur = dtEnd.difference(dtStart);
    if (dur.inHours >= 24 && dtStart.hour == 0 && dtStart.minute == 0) return "All Day";
    return "${DateFormat('h:mm a').format(dtStart)} - ${DateFormat('h:mm a').format(dtEnd)}";
  }

  String get category {
    final text = '$summary $description $location'.toLowerCase();
    if (text.contains('holiday') || text.contains('vacation') || text.contains('festival')) return 'Holiday';
    
    // Hash-based category assignment for multiple colors
    const categories = ['Purple', 'Work', 'Holiday', 'Personal', 'Meeting', 'Event'];
    return categories[summary.hashCode.abs() % categories.length];
  }

  String toIcsString() {
    final sb = StringBuffer();
    sb.writeln('BEGIN:VEVENT');
    sb.writeln('UID:$uid');
    sb.writeln('SUMMARY:$summary');
    if (description.isNotEmpty) {
      sb.writeln('DESCRIPTION:${description.replaceAll('\n', '\\n')}');
    }
    if (location.isNotEmpty) {
      sb.writeln('LOCATION:$location');
    }
    sb.writeln('DTSTART:${_formatUtcDateTime(dtStart)}');
    sb.writeln('DTEND:${_formatUtcDateTime(dtEnd)}');
    if (rawRrule != null && rawRrule!.isNotEmpty) {
      sb.writeln('RRULE:$rawRrule');
    }
    sb.writeln('END:VEVENT');
    return sb.toString();
  }

  String _formatUtcDateTime(DateTime dt) {
    final utc = dt.toUtc();
    final y = utc.year.toString().padLeft(4, '0');
    final m = utc.month.toString().padLeft(2, '0');
    final d = utc.day.toString().padLeft(2, '0');
    final h = utc.hour.toString().padLeft(2, '0');
    final min = utc.minute.toString().padLeft(2, '0');
    final sec = utc.second.toString().padLeft(2, '0');
    return '$y$m${d}T$h$min${sec}Z';
  }
}
