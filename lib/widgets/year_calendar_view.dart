import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../providers/calendar_provider.dart';
import '../theme/app_theme.dart';

class YearCalendarView extends StatelessWidget {
  final CalendarProvider provider;
  const YearCalendarView({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final year = provider.focusedMonth.year;
    final width = MediaQuery.of(context).size.width;
    
    // Determine grid columns based on screen width
    int crossAxisCount = 6;
    if (width < 600) {
      crossAxisCount = 2;
    } else if (width < 900) {
      crossAxisCount = 3;
    } else if (width < 1200) {
      crossAxisCount = 4;
    }

    return Container(
      decoration: BoxDecoration(
        color: context.bgPrimary,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.borderPrimary),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Year Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "$year",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.chevron_left, color: context.textSecondary),
                    onPressed: () {
                      provider.setFocusedMonth(DateTime(year - 1, 1, 1));
                    },
                  ),
                  Text(
                    "Year",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: context.textSecondary,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.chevron_right, color: context.textSecondary),
                    onPressed: () {
                      provider.setFocusedMonth(DateTime(year + 1, 1, 1));
                    },
                  ),
                ],
              ),
            ],
          ),
          Divider(color: context.borderPrimary, height: 24),

          // 12 Months Grid
          Expanded(
            child: GridView.builder(
              physics: const BouncingScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 20,
                mainAxisSpacing: 24,
                childAspectRatio: 0.85,
              ),
              itemCount: 12,
              itemBuilder: (context, index) {
                final monthNum = index + 1; // 1 to 12
                return _buildMiniMonthCard(context, year, monthNum);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniMonthCard(BuildContext context, int year, int month) {
    final firstDay = DateTime(year, month, 1);
    final monthName = DateFormat('MMMM').format(firstDay);
    final totalDays = DateTime(year, month + 1, 0).day;
    final startWeekday = (firstDay.weekday - 1) % 7; // Mon=0, Sun=6

    final totalCells = startWeekday + totalDays;
    final rowCount = (totalCells / 7.0).ceil();
    final gridItems = rowCount * 7;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: context.borderSecondary),
        borderRadius: BorderRadius.circular(8),
        color: context.bgPrimary,
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        // Month Title
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0, left: 4.0),
          child: Text(
            monthName,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: context.textPrimary,
            ),
          ),
        ),
        
        // Days of week header
        Row(
          children: ["M", "T", "W", "T", "F", "S", "S"].map((d) => Expanded(
            child: Center(
              child: Text(
                d,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: context.textMuted,
                ),
              ),
            ),
          )).toList(),
        ),
        const SizedBox(height: 4),

        // Mini Grid
        Expanded(
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
            ),
            itemCount: gridItems,
            itemBuilder: (context, index) {
              if (index < startWeekday || index >= startWeekday + totalDays) {
                return const SizedBox();
              }

              final dayNum = index - startWeekday + 1;
              final cellDate = DateTime(year, month, dayNum);
              final events = provider.getEventsForDate(cellDate);
              final isToday = DateTime.now().year == cellDate.year &&
                  DateTime.now().month == cellDate.month &&
                  DateTime.now().day == cellDate.day;

              return GestureDetector(
                onTap: () {
                  provider.setSelectedDate(cellDate);
                  provider.setFocusedMonth(cellDate);
                  provider.setCurrentView(CalendarView.month);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: isToday ? context.accentPrimary.withAlpha(30) : null,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "$dayNum",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                          color: isToday ? context.accentPrimary : context.textSecondary,
                        ),
                      ),
                      // Dot indicator if events exist
                      if (events.isNotEmpty)
                        Container(
                          width: 3.5,
                          height: 3.5,
                          margin: const EdgeInsets.only(top: 1),
                          decoration: BoxDecoration(
                            color: context.accentPrimary,
                            shape: BoxShape.circle,
                          ),
                        )
                      else
                        const SizedBox(height: 4.5),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ));
  }
}
