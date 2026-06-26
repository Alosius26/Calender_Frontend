import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/ics_event.dart';
import '../providers/calendar_provider.dart';
import '../theme/app_theme.dart';
import 'add_event_dialog.dart';

class WeekCalendarView extends StatelessWidget {
  final CalendarProvider provider;
  const WeekCalendarView({super.key, required this.provider});

  static const double _hourHeight = 48.0;
  static const double _timelineLeftOffset = 60.0;

  @override
  Widget build(BuildContext context) {
    final selectedDate = provider.selectedDate;
    // Calculate the start of the week (Monday)
    final monday = selectedDate.subtract(Duration(days: selectedDate.weekday - 1));
    final weekDays = List.generate(7, (i) => monday.add(Duration(days: i)));
    
    final today = DateTime.now();

    return Container(
      decoration: BoxDecoration(
        color: context.bgPrimary,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.borderPrimary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card (Days of week)
          Container(
            padding: const EdgeInsets.only(right: 16, top: 12, bottom: 12),
            decoration: BoxDecoration(
              color: context.bgSecondary,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(10),
                topRight: Radius.circular(10),
              ),
              border: Border(bottom: BorderSide(color: context.borderPrimary)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: _timelineLeftOffset,
                  child: _buildTimeZoneSelector(context),
                ),
                Expanded(
                  child: Row(
                    children: weekDays.map((date) {
                      final isToday = date.year == today.year && date.month == today.month && date.day == today.day;
                      return Expanded(
                        child: Column(
                          children: [
                            Text(
                              DateFormat('E').format(date),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isToday ? context.accentPrimary : context.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 32,
                              height: 32,
                              alignment: Alignment.center,
                              decoration: isToday ? BoxDecoration(
                                color: context.textPrimary,
                                shape: BoxShape.circle,
                              ) : null,
                              child: Text(
                                date.day.toString(),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                                  color: isToday ? context.bgPrimary : context.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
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
                            Container(
                              width: _timelineLeftOffset,
                              padding: const EdgeInsets.only(right: 12),
                              alignment: Alignment.topRight,
                              child: Text(
                                timeStr,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: context.textMuted),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(border: Border(top: BorderSide(color: context.borderPrimary))),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                  
                  // Vertical dividers for each day column
                  Positioned.fill(
                    left: _timelineLeftOffset,
                    child: Row(
                      children: List.generate(7, (index) => Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border(right: BorderSide(color: context.borderPrimary, width: index == 6 ? 0 : 1)),
                          ),
                        ),
                      )),
                    ),
                  ),
                  
                  // Event Columns
                  Positioned.fill(
                    left: _timelineLeftOffset,
                    child: Row(
                      children: weekDays.map((day) {
                        final events = provider.getEventsForDate(day);
                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTapUp: (details) async {
                              final dy = details.localPosition.dy;
                              final hour = (dy / _hourHeight).floor().clamp(0, 23);
                              final minute = (((dy % _hourHeight) / _hourHeight) * 60).floor();
                              final roundedMinute = (minute / 15).round() * 15;
                              
                              final startHour = roundedMinute == 60 ? (hour + 1) % 24 : hour;
                              final startMinute = roundedMinute == 60 ? 0 : roundedMinute;
                              
                              final draftStart = DateTime(day.year, day.month, day.day, startHour, startMinute);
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
                                      initialDate: day, 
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
                                final double height = (durationMinutes / 60.0) * _hourHeight < 35.0 ? 35.0 : (durationMinutes / 60.0) * _hourHeight;

                                return Positioned(
                                  top: top + 2,
                                  height: height - 4,
                                  left: 2,
                                  right: 2,
                                  child: _buildEventCard(context, e),
                                );
                              }).toList(),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  // Red Current Time Indicator Line (only if today is in week)
                  Builder(builder: (context) {
                    final now = provider.currentTime;
                    final topPos = (now.hour * _hourHeight) + (now.minute / 60.0 * _hourHeight);
                    
                    int todayIndex = weekDays.indexWhere((d) => d.year == now.year && d.month == now.month && d.day == now.day);
                    if (todayIndex == -1) return const SizedBox();

                    return Positioned(
                      top: topPos,
                      left: _timelineLeftOffset,
                      right: 0,
                      child: Row(
                        children: List.generate(7, (i) {
                          if (i == todayIndex) {
                            return Expanded(
                              child: Stack(
                                alignment: Alignment.centerLeft,
                                clipBehavior: Clip.none,
                                children: [
                                  Container(height: 2, color: context.accentRed),
                                  Positioned(left: -4, child: Container(width: 8, height: 8, decoration: BoxDecoration(color: context.accentRed, shape: BoxShape.circle))),
                                ],
                              ),
                            );
                          } else {
                            return Expanded(child: Container());
                          }
                        }),
                      ),
                    );
                  }),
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

    return GestureDetector(
      onTap: () => _showEventDetail(context, event),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(4),
          border: Border(left: BorderSide(color: border, width: 3)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              event.summary,
              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: text),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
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
            Flexible(child: Text(text, style: TextStyle(fontSize: 13, color: context.textBody))),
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
