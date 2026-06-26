import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:intl/intl.dart';
import '../providers/calendar_provider.dart';
import '../models/ics_event.dart';
import '../theme/app_theme.dart';
import 'add_event_dialog.dart';

class CalendarGrid extends StatefulWidget {
  final CalendarProvider provider;
  const CalendarGrid({super.key, required this.provider});

  @override
  State<CalendarGrid> createState() => _CalendarGridState();
}

class _CalendarGridState extends State<CalendarGrid> {
  DateTime _lastScrollTime = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final month = provider.focusedMonth;
    final firstDay = DateTime(month.year, month.month, 1);
    final offset = (firstDay.weekday - 1) % 7; // Mon=0
    final startDate = firstDay.subtract(Duration(days: offset));
    final today = DateTime.now();

    return Listener(
      onPointerSignal: (pointerSignal) {
        if (pointerSignal is PointerScrollEvent) {
          final now = DateTime.now();
          if (now.difference(_lastScrollTime).inMilliseconds > 500) {
            if (pointerSignal.scrollDelta.dy > 10) {
              _lastScrollTime = now;
              provider.navigateNext();
            } else if (pointerSignal.scrollDelta.dy < -10) {
              _lastScrollTime = now;
              provider.navigatePrevious();
            }
          }
        }
      },
      child: Container(
      decoration: BoxDecoration(border: Border.all(color: context.borderPrimary), borderRadius: BorderRadius.circular(10), color: context.bgPrimary),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Column(children: [
        // Header row
        Container(
          decoration: BoxDecoration(color: context.bgSecondary, borderRadius: const BorderRadius.only(topLeft: Radius.circular(10), topRight: Radius.circular(10))),
          child: Row(children: ["Mon", "Tues", "Wed", "Thu", "Fri", "Sat", "Sun"].map((d) =>
            Expanded(child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.borderPrimary))),
              child: Center(child: Text(d, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textMuted))),
            )),
          ).toList()),
        ),
        // 6 rows
        for (int row = 0; row < 6; row++)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: List.generate(7, (col) {
            final cellDate = startDate.add(Duration(days: row * 7 + col));
            final isCurrentMonth = cellDate.month == month.month;
            final isToday = cellDate.year == today.year && cellDate.month == today.month && cellDate.day == today.day;
            final isSelected = cellDate.year == provider.selectedDate.year && cellDate.month == provider.selectedDate.month && cellDate.day == provider.selectedDate.day;
            final events = provider.getEventsForDate(cellDate);

            return Expanded(child: GestureDetector(
              onTap: () => provider.setSelectedDate(cellDate),
              onDoubleTap: () {
                provider.setSelectedDate(cellDate);
                showDialog(
                  context: context,
                  builder: (_) => Dialog(
                    backgroundColor: Colors.transparent,
                    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: AddEventDialog(provider: provider),
                    ),
                  ),
                );
              },
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected ? (context.isDark ? const Color(0xFF42307D) : const Color(0xFFF9F5FF)) : (isCurrentMonth ? context.bgPrimary : context.bgSecondary),
                  border: Border(bottom: BorderSide(color: context.borderPrimary), right: col < 6 ? BorderSide(color: context.borderPrimary) : BorderSide.none),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
                    child: Row(children: [
                      if (isToday) Container(
                        width: 18, height: 18,
                        decoration: BoxDecoration(color: context.textPrimary, shape: BoxShape.circle),
                        child: Center(child: Text('${cellDate.day}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: context.bgPrimary))),
                      )
                      else Text('${cellDate.day}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: isCurrentMonth ? context.textSecondary : context.textBody, height: 1.0)),
                    ]),
                  ),
                  // Event pills
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...events.take(2).map((e) => _eventPill(context, e)),
                          if (events.length > 2) GestureDetector(
                            onTap: () => _showAllEventsDialog(context, cellDate, events),
                            child: Container(
                              margin: const EdgeInsets.fromLTRB(2, 2, 2, 0),
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              decoration: BoxDecoration(
                                color: context.isDark ? Colors.white12 : Colors.black.withAlpha(15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text("+${events.length - 2} more", style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: context.textBody, height: 1.1)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ]),
              ),
            ));
            })),
          ),
        ]),
      ),
    ));
  }

  (Color, Color) _getEventColors(BuildContext context, String category) {
    Color bg, fg;
    switch (category) {
      case 'Meeting': 
        bg = context.isDark ? const Color(0xFF42111C) : const Color(0xFFFFF1F3); 
        fg = context.isDark ? const Color(0xFFFDA29B) : const Color(0xFFC01048); 
        break;
      case 'Holiday': 
        bg = context.isDark ? const Color(0xFF052B18) : const Color(0xFFECFDF3); 
        fg = context.isDark ? const Color(0xFF6CE9A6) : const Color(0xFF027A48); 
        break;
      case 'Personal': 
        bg = context.isDark ? const Color(0xFF421E06) : const Color(0xFFFFFAEB); 
        fg = context.isDark ? const Color(0xFFFEC84B) : const Color(0xFFB54708); 
        break;
      case 'Work': 
        bg = context.isDark ? const Color(0xFF0B254E) : const Color(0xFFEFF8FF); 
        fg = context.isDark ? const Color(0xFF84CAFF) : const Color(0xFF175CD3); 
        break;
      case 'Purple': 
        bg = context.isDark ? const Color(0xFF2B1654) : const Color(0xFFF9F5FF); 
        fg = context.isDark ? const Color(0xFFD6BBFB) : const Color(0xFF7F56D9); 
        break;
      default: 
        bg = context.bgSecondary; 
        fg = context.textSecondary; 
        break;
    }
    return (bg, fg);
  }

  Widget _eventPill(BuildContext context, IcsEvent event) {
    final colors = _getEventColors(context, event.category);
    final bg = colors.$1;
    final fg = colors.$2;
    final cat = event.category;

    return GestureDetector(
      onTap: () => _showEventDetail(context, event),
      child: Container(
        margin: const EdgeInsets.fromLTRB(2, 1, 2, 0),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
        child: Row(children: [
          if (cat == 'Holiday') Padding(padding: const EdgeInsets.only(right: 2), child: Text('◆', style: TextStyle(fontSize: 6, color: fg))),
          Flexible(child: Text(event.summary, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: fg, height: 1.1), overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 2),
          Text(DateFormat('h:mm a').format(event.dtStart), style: TextStyle(fontSize: 8, color: fg.withAlpha(180), height: 1.1)),
        ]),
      ),
    );
  }

  void _showEventDetail(BuildContext context, IcsEvent event) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: AddEventDialog(provider: widget.provider, event: event),
        ),
      ),
    );
  }

  Widget _detailRow(BuildContext context, IconData icon, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [Icon(icon, size: 16, color: context.textMuted), const SizedBox(width: 8), Flexible(child: Text(text, style: TextStyle(fontSize: 13, color: context.textBody)))]),
  );

  void _showAllEventsDialog(BuildContext context, DateTime date, List<IcsEvent> events) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: context.bgPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400, maxHeight: 500),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('MMMM d, yyyy').format(date),
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: context.textBody),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, size: 20, color: context.textMuted),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: events.map((e) {
                        final colors = _getEventColors(context, e.category);
                        final bg = colors.$1;
                        final fg = colors.$2;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6.0),
                          child: GestureDetector(
                            onTap: () {
                              Navigator.pop(context);
                              _showEventDetail(context, e);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(e.summary, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${DateFormat('h:mm a').format(e.dtStart)} - ${DateFormat('h:mm a').format(e.dtEnd)}',
                                    style: TextStyle(fontSize: 11, color: fg.withAlpha(200)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
