import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/ics_event.dart';
import '../providers/calendar_provider.dart';
import '../theme/app_theme.dart';
import 'add_event_dialog.dart';

class DayCalendarView extends StatelessWidget {
  final CalendarProvider provider;
  const DayCalendarView({super.key, required this.provider});

  static const double _hourHeight = 48.0;
  static const double _timelineLeftOffset = 80.0;

  @override
  Widget build(BuildContext context) {
    final selectedDate = provider.selectedDate;
    final events = provider.getEventsForDate(selectedDate);
    final today = DateTime.now();
    final isToday = selectedDate.year == today.year && selectedDate.month == today.month && selectedDate.day == today.day;

    return Container(
      decoration: BoxDecoration(
        color: context.bgPrimary,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.borderPrimary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              color: context.bgSecondary,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(10),
                topRight: Radius.circular(10),
              ),
              border: Border(bottom: BorderSide(color: context.borderPrimary)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEEE, MMMM d, yyyy').format(selectedDate),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "${events.length} event${events.length == 1 ? '' : 's'} scheduled",
                      style: TextStyle(fontSize: 12, color: context.textMuted),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildTimeZoneSelector(context),
                    if (isToday) const SizedBox(width: 12),
                    if (isToday)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: context.isDark ? const Color(0xFF42307D) : const Color(0xFFF9F5FF),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: context.isDark ? const Color(0xFF6941C6) : const Color(0xFFD6BBFB)),
                        ),
                        child: Text(
                          "Today",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: context.accentPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Scrollable Timeline
          Expanded(
            child: SingleChildScrollView(
              child: Stack(
                children: [
                  // Hour Grid Lines & Labels
                  Column(
                    children: List.generate(24, (hour) {
                      final timeStr = DateFormat('h a').format(DateTime(2026, 1, 1, hour));
                      return SizedBox(
                        height: _hourHeight,
                        child: Row(
                          children: [
                            // Hour label
                            Container(
                              width: _timelineLeftOffset,
                              padding: const EdgeInsets.only(right: 12),
                              alignment: Alignment.topRight,
                              child: Text(
                                timeStr,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: context.textMuted,
                                ),
                              ),
                            ),
                            // Divider line
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(color: context.borderPrimary),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),

                  // Events absolute positioning & Tap detection
                  Positioned.fill(
                    left: _timelineLeftOffset,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) async {
                        final dy = details.localPosition.dy;
                        final hour = (dy / _hourHeight).floor().clamp(0, 23);
                        final minute = (((dy % _hourHeight) / _hourHeight) * 60).floor();
                        final roundedMinute = (minute / 15).round() * 15;
                        
                        final startHour = roundedMinute == 60 ? (hour + 1) % 24 : hour;
                        final startMinute = roundedMinute == 60 ? 0 : roundedMinute;
                        
                        final draftStart = DateTime(provider.selectedDate.year, provider.selectedDate.month, provider.selectedDate.day, startHour, startMinute);
                        final draftEnd = draftStart.add(const Duration(hours: 1));

                        provider.setDraftEvent(IcsEvent(
                          uid: 'draft',
                          summary: '(No title)',
                          description: '',
                          location: '',
                          dtStart: draftStart,
                          dtEnd: draftEnd,
                        ));
                        
                        await showDialog(
                          context: context,
                          builder: (_) => Dialog(
                            backgroundColor: Colors.transparent,
                            insetPadding: const EdgeInsets.all(24),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 500),
                              child: AddEventDialog(
                                provider: provider, 
                                initialDate: provider.selectedDate, 
                                initialTime: TimeOfDay(hour: startHour, minute: startMinute),
                              ),
                            ),
                          ),
                        );
                        
                        provider.clearDraftEvent();
                      },
                      child: Stack(
                        children: events.map((e) {
                          final startMinutes = e.dtStart.hour * 60 + e.dtStart.minute;
                          final durationMinutes = e.dtEnd.difference(e.dtStart).inMinutes;

                          final double top = (startMinutes / 60.0) * _hourHeight;
                          // Minimum height of 35px so event titles remain visible
                          final double height = (durationMinutes / 60.0) * _hourHeight < 35.0
                              ? 35.0
                              : (durationMinutes / 60.0) * _hourHeight;

                          return Positioned(
                            top: top + 2,
                            height: height - 4,
                            left: 8,
                            right: 16,
                            child: _buildEventCard(context, e),
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                  // Red Current Time Indicator Line (only if today)
                  if (isToday)
                    Builder(
                      builder: (context) {
                        final now = provider.currentTime;
                        final topPos = (now.hour * _hourHeight) + (now.minute / 60.0 * _hourHeight);
                        return Positioned(
                          top: topPos,
                          left: _timelineLeftOffset - 8,
                          right: 0,
                          child: Stack(
                            alignment: Alignment.centerLeft,
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                height: 2,
                                color: context.accentRed,
                              ),
                              Positioned(
                                left: -4,
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: context.accentRed,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventCard(BuildContext context, IcsEvent event) {
    Color bg, border, text;
    switch (event.category) {
      case 'Meeting':
        bg = context.isDark ? const Color(0xFF42111C) : const Color(0xFFFFF1F3);
        border = context.isDark ? const Color(0xFFF04438) : const Color(0xFFFDA29B);
        text = context.isDark ? const Color(0xFFFDA29B) : const Color(0xFFC01048);
        break;
      case 'Holiday':
        bg = context.isDark ? const Color(0xFF052B18) : const Color(0xFFECFDF3);
        border = context.isDark ? const Color(0xFF12B76A) : const Color(0xFF6CE9A6);
        text = context.isDark ? const Color(0xFF6CE9A6) : const Color(0xFF027A48);
        break;
      case 'Personal':
        bg = context.isDark ? const Color(0xFF421E06) : const Color(0xFFFFFAEB);
        border = context.isDark ? const Color(0xFFF79009) : const Color(0xFFFEDF89);
        text = context.isDark ? const Color(0xFFFEC84B) : const Color(0xFFB54708);
        break;
      case 'Work':
        bg = context.isDark ? const Color(0xFF0B254E) : const Color(0xFFEFF8FF);
        border = context.isDark ? const Color(0xFF2E90FA) : const Color(0xFF84CAFF);
        text = context.isDark ? const Color(0xFF84CAFF) : const Color(0xFF175CD3);
        break;
      case 'Purple':
        bg = context.isDark ? const Color(0xFF2B1654) : const Color(0xFFF9F5FF);
        border = context.isDark ? const Color(0xFF9E77ED) : const Color(0xFFD6BBFB);
        text = context.isDark ? const Color(0xFFD6BBFB) : const Color(0xFF7F56D9);
        break;
      default:
        bg = context.bgSecondary;
        border = context.borderSecondary;
        text = context.textSecondary;
    }

    final duration = event.dtEnd.difference(event.dtStart);
    final isShort = duration.inMinutes < 45;

    return GestureDetector(
      onTap: () => _showEventDetail(context, event),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(6),
          border: Border(left: BorderSide(color: border, width: 4)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: isShort ? MainAxisAlignment.center : MainAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    event.summary,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: text,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  DateFormat('h:mm a').format(event.dtStart),
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                    color: text.withAlpha(200),
                  ),
                ),
              ],
            ),
            if (!isShort) ...[
              const SizedBox(height: 2),
              if (event.location.isNotEmpty)
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 10, color: text.withAlpha(180)),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        event.location,
                        style: TextStyle(fontSize: 10, color: text.withAlpha(180)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              if (event.description.isNotEmpty && duration.inMinutes >= 60) ...[
                const SizedBox(height: 2),
                Expanded(
                  child: Text(
                    event.description,
                    style: TextStyle(
                      fontSize: 9.5,
                      color: text.withAlpha(150),
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                ),
              ],
            ],
          ],
        ),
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
          child: AddEventDialog(provider: provider, event: event),
        ),
      ),
    );
  }

  Widget _detailRow(BuildContext context, IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 16, color: context.textMuted),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                text,
                style: TextStyle(fontSize: 13, color: context.textBody),
              ),
            ),
          ],
        ),
      );

  Widget _buildTimeZoneSelector(BuildContext context) {
    return PopupMenuButton<String>(
      initialValue: provider.selectedTimeZone,
      onSelected: (String tz) => provider.setTimeZone(tz),
      color: context.bgPrimary,
      tooltip: "Select Time Zone",
      child: Container(
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(provider.selectedTimeZone == 'Local' ? 'IND' : provider.selectedTimeZone, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: context.textMuted)),
            Icon(Icons.arrow_drop_down, size: 14, color: context.textMuted),
          ],
        ),
      ),
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'Local', child: Text("Local (IND)", style: TextStyle(fontSize: 12))),
        const PopupMenuItem(value: 'UK', child: Text("UK Time", style: TextStyle(fontSize: 12))),
        const PopupMenuItem(value: 'USA', child: Text("USA Time", style: TextStyle(fontSize: 12))),
      ],
    );
  }
}
