import 'package:flutter/material.dart';
import '../models/ics_event.dart';
import '../utils/ics_parser.dart';

enum CalendarView { day, week, month, year }

class CalendarProvider extends ChangeNotifier {
  List<IcsEvent> _events = [];
  DateTime _selectedDate = DateTime.now();
  DateTime _focusedMonth = DateTime.now();
  String _currentSourceName = 'Sample: Work & Sprint Calendar';
  String? _parseError;
  CalendarView _currentView = CalendarView.month;
  String _selectedTimeZone = 'Local';

  List<IcsEvent> get events => _events;
  String get selectedTimeZone => _selectedTimeZone;

  DateTime get currentTime {
    final nowUtc = DateTime.now().toUtc();
    if (_selectedTimeZone == 'UK') {
      return nowUtc.add(const Duration(hours: 1)); // BST roughly
    } else if (_selectedTimeZone == 'USA') {
      return nowUtc.subtract(const Duration(hours: 4)); // EDT roughly
    }
    return DateTime.now();
  }

  void setTimeZone(String tz) {
    _selectedTimeZone = tz;
    notifyListeners();
  }
  DateTime get selectedDate => _selectedDate;
  DateTime get focusedMonth => _focusedMonth;
  String get currentSourceName => _currentSourceName;
  String? get parseError => _parseError;
  CalendarView get currentView => _currentView;

  void setCurrentView(CalendarView view) {
    _currentView = view;
    notifyListeners();
  }

  CalendarProvider() { loadSample('work'); }

  void setSelectedDate(DateTime d) { _selectedDate = DateTime(d.year, d.month, d.day); notifyListeners(); }
  void setFocusedMonth(DateTime d) { _focusedMonth = DateTime(d.year, d.month, 1); notifyListeners(); }
  
  void navigateNext() {
    switch (_currentView) {
      case CalendarView.day:
        _selectedDate = _selectedDate.add(const Duration(days: 1));
        _focusedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
        break;
      case CalendarView.week:
        _selectedDate = _selectedDate.add(const Duration(days: 7));
        _focusedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
        break;
      case CalendarView.month:
        _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
        break;
      case CalendarView.year:
        _focusedMonth = DateTime(_focusedMonth.year + 1, _focusedMonth.month, 1);
        break;
    }
    notifyListeners();
  }

  void navigatePrevious() {
    switch (_currentView) {
      case CalendarView.day:
        _selectedDate = _selectedDate.subtract(const Duration(days: 1));
        _focusedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
        break;
      case CalendarView.week:
        _selectedDate = _selectedDate.subtract(const Duration(days: 7));
        _focusedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
        break;
      case CalendarView.month:
        _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
        break;
      case CalendarView.year:
        _focusedMonth = DateTime(_focusedMonth.year - 1, _focusedMonth.month, 1);
        break;
    }
    notifyListeners();
  }

  IcsEvent? _draftEvent;
  IcsEvent? get draftEvent => _draftEvent;

  void setDraftEvent(IcsEvent event) {
    _draftEvent = event;
    notifyListeners();
  }

  void clearDraftEvent() {
    if (_draftEvent != null) {
      _draftEvent = null;
      notifyListeners();
    }
  }

  final Map<String, List<IcsEvent>> _dailyEventsCache = {};

  void _clearCache() {
    _dailyEventsCache.clear();
  }

  List<IcsEvent> getEventsForDate(DateTime d) {
    final key = "${d.year}-${d.month}-${d.day}";
    List<IcsEvent> eventsForDay;
    if (_dailyEventsCache.containsKey(key)) {
      eventsForDay = _dailyEventsCache[key]!;
    } else {
      eventsForDay = _events.where((e) => e.occursOn(d)).toList();
      _dailyEventsCache[key] = eventsForDay;
    }
    if (_draftEvent != null && _draftEvent!.occursOn(d)) {
      return [...eventsForDay, _draftEvent!];
    }
    return eventsForDay;
  }

  void addEvent(IcsEvent event) {
    _events.add(event);
    _clearCache();
    notifyListeners();
  }

  void deleteEvent(String uid) {
    _events.removeWhere((e) => e.uid == uid);
    _clearCache();
    notifyListeners();
  }

  String generateIcsString() {
    final sb = StringBuffer();
    sb.writeln('BEGIN:VCALENDAR');
    sb.writeln('VERSION:2.0');
    sb.writeln('PRODID:-//Untitled UI//Calendar ICS Generator//EN');
    for (final event in _events) {
      sb.write(event.toIcsString());
    }
    sb.writeln('END:VCALENDAR');
    return sb.toString();
  }

  void loadIcsText(String text, {String sourceName = 'Imported ICS'}) {
    try {
      _parseError = null;
      final parsed = IcsParser.parse(text);
      if (parsed.isEmpty) { _parseError = "No valid events found."; }
      else {
        _events = parsed; _currentSourceName = sourceName;
        _clearCache();
        if (_events.isNotEmpty) {
          _selectedDate = DateTime(_events.first.dtStart.year, _events.first.dtStart.month, _events.first.dtStart.day);
          _focusedMonth = DateTime(_events.first.dtStart.year, _events.first.dtStart.month, 1);
        }
      }
    } catch (e) { _parseError = "Failed to parse ICS."; debugPrint(e.toString()); }
    notifyListeners();
  }

  void loadSample(String key) {
    _parseError = null;
    String ics = '';
    switch (key) {
      case 'work': ics = _workSample; _currentSourceName = 'Sample: Work & Sprint Calendar'; break;
      case 'holidays': ics = _holidaySample; _currentSourceName = 'Sample: Global Holidays 2026'; break;
      case 'personal': ics = _personalSample; _currentSourceName = 'Sample: Personal Goals & Routine'; break;
      default: ics = _workSample; _currentSourceName = 'Sample: Work & Sprint Calendar';
    }
    _events = IcsParser.parse(ics);
    _clearCache();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _focusedMonth = DateTime(now.year, now.month, 1);
    notifyListeners();
  }

  static const _workSample = '''BEGIN:VCALENDAR
VERSION:2.0
BEGIN:VEVENT
DTSTART:20260619T093000Z
DTEND:20260619T100000Z
UID:w1@ex.com
SUMMARY:Daily Standup Meeting
DESCRIPTION:Daily team sync and blocker check-in.
LOCATION:Google Meet
RRULE:FREQ=DAILY;UNTIL=20261231T235959Z
END:VEVENT
BEGIN:VEVENT
DTSTART:20260619T140000Z
DTEND:20260619T153000Z
UID:w2@ex.com
SUMMARY:Sprint Review & Retro
DESCRIPTION:End of sprint demo and retrospection.
LOCATION:Meeting Room Alpha
END:VEVENT
BEGIN:VEVENT
DTSTART;VALUE=DATE:20260624
DTEND;VALUE=DATE:20260626
UID:w3@ex.com
SUMMARY:System Architecture Offsite
DESCRIPTION:Deep dive into microservices transition. All-day workshop.
LOCATION:Grand Plaza Conference Center
END:VEVENT
BEGIN:VEVENT
DTSTART:20260622T110000Z
DTEND:20260622T120000Z
UID:w4@ex.com
SUMMARY:One-on-One Sync with Manager
DESCRIPTION:Career path feedback and roadmap alignment.
LOCATION:Zoom
RRULE:FREQ=WEEKLY;INTERVAL=1;UNTIL=20260901T000000Z
END:VEVENT
BEGIN:VEVENT
DTSTART:20260629T150000Z
DTEND:20260629T160000Z
UID:w5@ex.com
SUMMARY:UI/UX Design Review
DESCRIPTION:Reviewing calendar dashboard mocks and animations.
LOCATION:Figma Space
END:VEVENT
BEGIN:VEVENT
DTSTART:20260618T100000Z
DTEND:20260618T113000Z
UID:w6@ex.com
SUMMARY:Backend Deployment Pipeline
DESCRIPTION:CI/CD pipelines and Kubernetes setup.
LOCATION:Slack #devops
END:VEVENT
BEGIN:VEVENT
DTSTART:20260622T130000Z
DTEND:20260622T140000Z
UID:w7@ex.com
SUMMARY:Marketing Sync
DESCRIPTION:Discuss Q3 marketing strategies.
LOCATION:Zoom
END:VEVENT
BEGIN:VEVENT
DTSTART:20260622T143000Z
DTEND:20260622T150000Z
UID:w8@ex.com
SUMMARY:Quick Catchup
DESCRIPTION:Touch base with the design team.
LOCATION:Slack Huddle
END:VEVENT
BEGIN:VEVENT
DTSTART:20260622T153000Z
DTEND:20260622T163000Z
UID:w9@ex.com
SUMMARY:Client Presentation
DESCRIPTION:Present the new calendar app features.
LOCATION:Google Meet
END:VEVENT
BEGIN:VEVENT
DTSTART:20260622T170000Z
DTEND:20260622T173000Z
UID:w10@ex.com
SUMMARY:Daily Wrap-up
DESCRIPTION:End of day summary.
LOCATION:Office
END:VEVENT
BEGIN:VEVENT
DTSTART:20260622T180000Z
DTEND:20260622T190000Z
UID:w11@ex.com
SUMMARY:Dinner with Client
DESCRIPTION:Networking dinner.
LOCATION:Downtown Restaurant
END:VEVENT
END:VCALENDAR''';

  static const _holidaySample = '''BEGIN:VCALENDAR
VERSION:2.0
BEGIN:VEVENT
DTSTART;VALUE=DATE:20260619
DTEND;VALUE=DATE:20260620
UID:h1@ex.com
SUMMARY:Juneteenth Independence Day
DESCRIPTION:Federal holiday commemorating emancipation.
LOCATION:United States
RRULE:FREQ=YEARLY
END:VEVENT
BEGIN:VEVENT
DTSTART;VALUE=DATE:20260621
DTEND;VALUE=DATE:20260622
UID:h2@ex.com
SUMMARY:Father's Day
DESCRIPTION:Celebrating fathers worldwide.
LOCATION:Worldwide
RRULE:FREQ=YEARLY
END:VEVENT
BEGIN:VEVENT
DTSTART;VALUE=DATE:20260704
DTEND;VALUE=DATE:20260705
UID:h3@ex.com
SUMMARY:Independence Day (4th of July)
DESCRIPTION:US Declaration of Independence anniversary.
LOCATION:United States
RRULE:FREQ=YEARLY
END:VEVENT
BEGIN:VEVENT
DTSTART;VALUE=DATE:20261225
DTEND;VALUE=DATE:20261226
UID:h4@ex.com
SUMMARY:Christmas Day
DESCRIPTION:Annual festival.
LOCATION:Global
RRULE:FREQ=YEARLY
END:VEVENT
END:VCALENDAR''';

  static const _personalSample = '''BEGIN:VCALENDAR
VERSION:2.0
BEGIN:VEVENT
DTSTART:20260619T063000Z
DTEND:20260619T073000Z
UID:p1@ex.com
SUMMARY:Morning Gym Workout
DESCRIPTION:Cardio and strength training routine.
LOCATION:Fitness Core Gym
RRULE:FREQ=DAILY;UNTIL=20261001T000000Z
END:VEVENT
BEGIN:VEVENT
DTSTART:20260620T160000Z
DTEND:20260620T170000Z
UID:p2@ex.com
SUMMARY:Guitar Lesson
DESCRIPTION:Practice fingerstyle picking patterns.
LOCATION:Music Academy
RRULE:FREQ=WEEKLY;UNTIL=20261231T000000Z
END:VEVENT
BEGIN:VEVENT
DTSTART:20260623T150000Z
DTEND:20260623T160000Z
UID:p3@ex.com
SUMMARY:Dentist Appointment
DESCRIPTION:Bi-annual checkup and cleaning.
LOCATION:Bright Smiles Dental
END:VEVENT
BEGIN:VEVENT
DTSTART:20260627T183000Z
DTEND:20260627T230000Z
UID:p4@ex.com
SUMMARY:Sarah's Birthday Party
DESCRIPTION:Dinner party. Bring a present!
LOCATION:The Sky Lounge
END:VEVENT
END:VCALENDAR''';
}
