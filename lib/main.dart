import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'models/ics_event.dart';
import 'providers/calendar_provider.dart';
import 'theme/app_theme.dart';
import 'widgets/calendar_grid.dart';
import 'widgets/ics_import_panel.dart';
import 'widgets/add_event_dialog.dart';
import 'widgets/ics_export_panel.dart';
import 'widgets/day_calendar_view.dart';
import 'widgets/week_calendar_view.dart';
import 'widgets/year_calendar_view.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, ThemeMode currentMode, __) {
        return MaterialApp(
          title: 'Untitled UI Calendar',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: currentMode,
          home: const CalendarDashboard(),
        );
      },
    );
  }
}

class CalendarDashboard extends StatefulWidget {
  const CalendarDashboard({super.key});

  @override
  State<CalendarDashboard> createState() => _CalendarDashboardState();
}

class _CalendarDashboardState extends State<CalendarDashboard> {
  late final CalendarProvider _provider;
  final ValueNotifier<bool> _isSidebarHovered = ValueNotifier(false);
  final ValueNotifier<bool> _isEventsListExpanded = ValueNotifier(false);
  final ValueNotifier<bool> _isGroupListExpanded = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _provider = CalendarProvider();
  }

  @override
  void dispose() {
    _provider.dispose();
    _isSidebarHovered.dispose();
    _isEventsListExpanded.dispose();
    _isGroupListExpanded.dispose();
    super.dispose();
  }

  void _showImportDialog() {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: IcsImportPanel(provider: _provider),
        ),
      ),
    );
  }

  void _showAddEventDialog() {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AddEventDialog(provider: _provider),
        ),
      ),
    );
  }

  void _showEventDetail(BuildContext context, IcsEvent event) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AddEventDialog(provider: _provider, event: event),
        ),
      ),
    );
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: IcsExportPanel(provider: _provider),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      backgroundColor: context.bgPrimary,
      drawer: !isDesktop ? Drawer(child: _buildSidebar(isExpanded: true)) : null,
      body: ListenableBuilder(
        listenable: _provider,
        builder: (context, _) => Stack(
          children: [
            Row(
              children: [
                if (isDesktop) 
                  MouseRegion(
                    onEnter: (_) => _isSidebarHovered.value = true,
                    onExit: (_) => _isSidebarHovered.value = false,
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _isSidebarHovered,
                      builder: (context, isHovered, child) => AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeInOut,
                        width: isHovered ? 250 : 70,
                        clipBehavior: Clip.hardEdge,
                        decoration: BoxDecoration(
                          color: context.isDark ? const Color(0xFFFAF3F5) : null,
                          gradient: context.isDark ? null : const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFF321238),
                              Color(0xFF24102F),
                              Color(0xFF1A1025),
                            ],
                          ),
                          borderRadius: const BorderRadius.only(topRight: Radius.circular(16), bottomRight: Radius.circular(16)),
                          border: Border.all(color: context.isDark ? Colors.black12 : Colors.white24),
                        ),
                        child: OverflowBox(
                          minWidth: 250,
                          maxWidth: 250,
                          alignment: Alignment.centerLeft,
                          child: _buildSidebar(isExpanded: isHovered),
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: Column(
                    children: [
                      _buildToolbar(isDesktop),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                          child: _buildCalendarContent(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (isDesktop)
              _StaggeredCalendarText(isHoveredNotifier: _isSidebarHovered),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarContent() {
    switch (_provider.currentView) {
      case CalendarView.day:
        return DayCalendarView(provider: _provider);
      case CalendarView.week:
        return WeekCalendarView(provider: _provider);
      case CalendarView.year:
        return YearCalendarView(provider: _provider);
      case CalendarView.month:
        return CalendarGrid(provider: _provider);
    }
  }

  Color _getCategoryColor(String cat) {
    switch (cat) {
      case 'Meeting': return context.isDark ? const Color(0xFFF04438) : const Color(0xFFC01048);
      case 'Holiday': return context.isDark ? const Color(0xFF32D583) : const Color(0xFF027A48);
      case 'Personal': return context.isDark ? const Color(0xFFFDB022) : const Color(0xFFB54708);
      case 'Work': return context.isDark ? const Color(0xFF53B1FD) : const Color(0xFF175CD3);
      case 'Purple': return context.accentPrimary;
      default: return context.textSecondary;
    }
  }

  List<Widget> _buildSidebarEvents(bool isExpanded) {
    final selectedEvents = _provider.getEventsForDate(_provider.selectedDate);
    if (selectedEvents.isEmpty) {
      if (!isExpanded) return [];
      return [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            "No events on ${DateFormat('MMM d').format(_provider.selectedDate)}",
            style: TextStyle(fontSize: 11, color: context.textMuted, fontStyle: FontStyle.italic),
          ),
        )
      ];
    }
    return selectedEvents.map((e) => _sidebarEventItem(e, isExpanded)).toList();
  }

  Widget _sidebarEventItem(IcsEvent event, bool isExpanded) {
    Color bg, border, text, iconBg;
    IconData eventIcon;
    switch (event.category) {
      case 'Meeting':
        bg = context.isDark ? const Color(0xFF4A1525) : const Color(0xFFFDF2F8);
        border = context.isDark ? const Color(0xFFF04438) : const Color(0xFFC11574);
        text = context.isDark ? const Color(0xFFFDA29B) : const Color(0xFFC11574);
        iconBg = context.isDark ? const Color(0xFF6B1A38) : const Color(0xFFFCE7F3);
        eventIcon = Icons.calendar_today_outlined;
        break;
      case 'Holiday':
        bg = context.isDark ? const Color(0xFF052B18) : const Color(0xFFECFDF3);
        border = context.isDark ? const Color(0xFF12B76A) : const Color(0xFF027A48);
        text = context.isDark ? const Color(0xFF6CE9A6) : const Color(0xFF027A48);
        iconBg = context.isDark ? const Color(0xFF0A4A2B) : const Color(0xFFD1FADF);
        eventIcon = Icons.calendar_today_outlined;
        break;
      case 'Personal':
        bg = context.isDark ? const Color(0xFF421E06) : const Color(0xFFFFFAEB);
        border = context.isDark ? const Color(0xFFF79009) : const Color(0xFFB54708);
        text = context.isDark ? const Color(0xFFFEC84B) : const Color(0xFFB54708);
        iconBg = context.isDark ? const Color(0xFF5C2A0A) : const Color(0xFFFEF0C7);
        eventIcon = Icons.coffee_outlined;
        break;
      case 'Work':
        bg = context.isDark ? const Color(0xFF0B254E) : const Color(0xFFEFF8FF);
        border = context.isDark ? const Color(0xFF2E90FA) : const Color(0xFF175CD3);
        text = context.isDark ? const Color(0xFF84CAFF) : const Color(0xFF175CD3);
        iconBg = context.isDark ? const Color(0xFF153A70) : const Color(0xFFD1E9FF);
        eventIcon = Icons.language;
        break;
      case 'Purple':
        bg = context.isDark ? const Color(0xFF2B1654) : const Color(0xFFF9F5FF);
        border = const Color(0xFF6D42E0);
        text = context.isDark ? const Color(0xFFD6BBFB) : const Color(0xFF6941C6);
        iconBg = context.isDark ? const Color(0xFF3E1C7A) : const Color(0xFFE9D7FE);
        eventIcon = Icons.person_outline;
        break;
      default:
        bg = context.bgSecondary;
        border = context.textSecondary;
        text = context.textSecondary;
        iconBg = context.bgTertiary;
        eventIcon = Icons.event;
    }

    Widget circleIcon = Container(
      width: 36, height: 36,
      decoration: BoxDecoration(
        color: isExpanded ? iconBg : Colors.transparent,
        shape: BoxShape.circle,
        border: !isExpanded ? Border.all(color: border.withAlpha(120), width: 1.5) : null,
      ),
      child: Center(child: Icon(eventIcon, size: 16, color: border)),
    );

    if (!isExpanded) {
      return GestureDetector(
        onTap: () => _showEventDetail(context, event),
        child: Container(
          height: 56,
          margin: const EdgeInsets.only(bottom: 8),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: 15),
          child: circleIcon,
        ),
      );
    }

    return GestureDetector(
      onTap: () => _showEventDetail(context, event),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(8),
            bottomRight: Radius.circular(8),
            topLeft: Radius.circular(3),
            bottomLeft: Radius.circular(3),
          ),
          border: Border(left: BorderSide(color: border, width: 4)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            circleIcon,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event.summary, style: TextStyle(color: text, fontWeight: FontWeight.bold, fontSize: 13), overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                  Text("${DateFormat('MMM d').format(event.dtStart)} • ${DateFormat('h:mm a').format(event.dtStart)}", style: TextStyle(color: text.withAlpha(200), fontSize: 11, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarGroupItem(String title, bool isExpanded) {
    Color bg = context.isDark ? const Color(0xFF2B1654) : const Color(0xFFF9F5FF);
    Color border = const Color(0xFF6D42E0);
    Color text = context.isDark ? const Color(0xFFD6BBFB) : const Color(0xFF6941C6);
    Color iconBg = context.isDark ? const Color(0xFF3E1C7A) : const Color(0xFFE9D7FE);
    IconData eventIcon = Icons.group_work_outlined;

    Widget circleIcon = Container(
      width: 36, height: 36,
      decoration: BoxDecoration(
        color: isExpanded ? iconBg : Colors.transparent,
        shape: BoxShape.circle,
        border: !isExpanded ? Border.all(color: border.withAlpha(120), width: 1.5) : null,
      ),
      child: Center(child: Icon(eventIcon, size: 16, color: border)),
    );

    if (!isExpanded) {
      return Container(
        height: 56,
        margin: const EdgeInsets.only(bottom: 8),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 15),
        child: circleIcon,
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(8),
          bottomRight: Radius.circular(8),
          topLeft: Radius.circular(3),
          bottomLeft: Radius.circular(3),
        ),
        border: Border(left: BorderSide(color: border, width: 4)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          circleIcon,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: text, fontWeight: FontWeight.bold, fontSize: 13), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text("Group workspace", style: TextStyle(color: text.withAlpha(200), fontSize: 11, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── SIDEBAR ───
  Widget _buildSidebar({bool isExpanded = true}) {
    final sidebarTextColor = context.isDark ? Colors.black87 : Colors.white;
    final sidebarTextMuted = context.isDark ? Colors.black54 : Colors.white70;
    final dividerColor = context.isDark ? Colors.black12 : const Color(0xFF3A2A44);

    return Container(
      color: Colors.transparent, // Background handled by AnimatedContainer
      child: Column(
        children: [
          // Logo
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
            child: Row(
              children: [
                Container(
                  width: 30, height: 30,
                  decoration: BoxDecoration(color: const Color(0xFF8A2043), borderRadius: BorderRadius.circular(8)),
                  child: const Center(child: Icon(Icons.calendar_today, color: Colors.white, size: 16)),
                ),
                if (isExpanded) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text("Calendar", style: TextStyle(color: MediaQuery.of(context).size.width > 900 ? Colors.transparent : sidebarTextColor, fontSize: 17, fontWeight: FontWeight.bold, letterSpacing: -0.5), overflow: TextOverflow.ellipsis),
                  ),
                ],
              ],
            ),
          ),
          Divider(color: dividerColor, height: 1),
          // Nav items
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: isExpanded ? 12 : 8, vertical: 8),
              children: [
                InkWell(
                  onTap: () => _isEventsListExpanded.value = !_isEventsListExpanded.value,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12, top: 8),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 23, top: 8, bottom: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        Icon(Icons.event_note_outlined, size: 20, color: sidebarTextMuted),
                        if (isExpanded) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Events",
                              style: TextStyle(color: sidebarTextColor, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                            ),
                          ),
                        ]
                      ],
                    ),
                  ),
                ),
                if (isExpanded)
                  ValueListenableBuilder<bool>(
                    valueListenable: _isEventsListExpanded,
                    builder: (context, expanded, child) {
                      if (expanded) return Column(children: _buildSidebarEvents(isExpanded));
                      return const SizedBox.shrink();
                    },
                  ),
                InkWell(
                  onTap: () => _isGroupListExpanded.value = !_isGroupListExpanded.value,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12, top: 12),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 23, top: 8, bottom: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        Icon(Icons.workspaces_outline, size: 20, color: sidebarTextMuted),
                        if (isExpanded) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Group",
                              style: TextStyle(color: sidebarTextColor, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                            ),
                          ),
                        ]
                      ],
                    ),
                  ),
                ),
                if (isExpanded)
                  ValueListenableBuilder<bool>(
                    valueListenable: _isGroupListExpanded,
                    builder: (context, expanded, child) {
                      if (expanded) {
                        return Column(
                          children: [
                            _buildSidebarGroupItem("BOTSEDGE", isExpanded),
                          ],
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
              ],
            ),
          ),
          // Profile
          Divider(color: dividerColor, height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(17, 14, 14, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.green,
                  child: Text("S", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                if (isExpanded) ...[
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text("Sienna Hewitt", style: TextStyle(color: sidebarTextColor, fontSize: 12, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                    Text("sienna@untitledui.com", style: TextStyle(color: sidebarTextMuted, fontSize: 10), overflow: TextOverflow.ellipsis),
                  ])),
                  Icon(Icons.unfold_more, color: sidebarTextMuted, size: 16),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String t, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: context.textMuted),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              t,
              style: TextStyle(color: context.textMuted, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.8),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, bool active, {String? badge, Color? dotColor, bool isExpanded = true, VoidCallback? onTap}) {
    final sidebarTextColor = context.isDark ? Colors.black87 : Colors.white;
    final sidebarTextMuted = context.isDark ? Colors.black54 : Colors.white70;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 1),
      decoration: BoxDecoration(color: active ? (context.isDark ? const Color(0xFF42307D) : Colors.white.withOpacity(0.1)) : null, borderRadius: BorderRadius.circular(6)),
      child: ListTile(
        onTap: onTap,
        dense: true, visualDensity: const VisualDensity(vertical: -3),
        contentPadding: EdgeInsets.symmetric(horizontal: isExpanded ? 16 : 8),
        leading: Icon(icon, size: dotColor != null ? 10 : 18, color: active ? (context.isDark ? context.accentPrimary : Colors.white) : dotColor ?? sidebarTextMuted),
        title: isExpanded ? Text(label, style: TextStyle(fontSize: 13, fontWeight: active ? FontWeight.bold : FontWeight.w500, color: active ? (context.isDark ? context.accentPrimary : Colors.white) : sidebarTextColor), overflow: TextOverflow.ellipsis) : null,
        trailing: isExpanded && badge != null ? Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1), decoration: BoxDecoration(color: context.bgTertiary, borderRadius: BorderRadius.circular(10)), child: Text(badge, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: sidebarTextColor))) : null,
      ),
    );
  }

  // ─── TOOLBAR ───
  Widget _buildToolbar(bool isDesktop) {
    final monthStr = DateFormat('MMMM yyyy').format(_provider.focusedMonth);
    return Padding(
      padding: EdgeInsets.fromLTRB(24, isDesktop ? 24 : 14, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text("Calendar", style: TextStyle(color: isDesktop ? Colors.transparent : context.textPrimary, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: -0.5)),
          ),
          // Navigation row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Month label
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: context.bgTertiary, borderRadius: BorderRadius.circular(6), border: Border.all(color: context.borderPrimary)),
                  child: Text(DateFormat('MMM').format(_provider.focusedMonth).toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: context.textMuted)),
                ),
                const SizedBox(width: 10),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(monthStr, style: TextStyle(color: context.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                  Text("${DateFormat('MMM d').format(DateTime(_provider.focusedMonth.year, _provider.focusedMonth.month, 1))} - ${DateFormat('MMM d, yyyy').format(DateTime(_provider.focusedMonth.year, _provider.focusedMonth.month + 1, 0))}", style: TextStyle(color: context.textMuted, fontSize: 11)),
                ]),
              ]),
              // Actions
              Row(children: [
                // Search
                if (isDesktop) ...[
                  SizedBox(
                    width: 160, height: 36,
                    child: TextField(
                      style: TextStyle(color: context.textPrimary, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Search', 
                        hintStyle: TextStyle(color: context.textMuted, fontSize: 12), 
                        prefixIcon: Icon(Icons.search, size: 16, color: context.textMuted), 
                        contentPadding: EdgeInsets.zero, 
                        filled: true, 
                        fillColor: context.bgPrimary, 
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: context.borderSecondary)), 
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: context.accentPrimary))
                      )
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                _navGroup(),
                const SizedBox(width: 8),
                _viewDropdown(),
                const SizedBox(width: 8),
                _moreDropdown(),
                const SizedBox(width: 8),
                _addEventBtn(),
                const SizedBox(width: 8),
                // Theme Toggle
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(color: context.bgPrimary, borderRadius: BorderRadius.circular(8), border: Border.all(color: context.borderSecondary)),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: Icon(context.isDark ? Icons.light_mode : Icons.dark_mode, color: context.textMuted, size: 18),
                    onPressed: () {
                      themeNotifier.value = context.isDark ? ThemeMode.light : ThemeMode.dark;
                    },
                  ),
                ),
              ]),
            ],
          ),
        ],
      ),
    );
  }



  Widget _navGroup() {
    return Container(
      height: 36,
      decoration: BoxDecoration(color: context.bgPrimary, borderRadius: BorderRadius.circular(8), border: Border.all(color: context.borderSecondary)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(icon: Icon(Icons.chevron_left, size: 18, color: context.textSecondary), onPressed: _provider.navigatePrevious, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32)),
        Container(width: 1, height: 20, color: context.borderPrimary),
        InkWell(
          onTap: () { _provider.setSelectedDate(DateTime.now()); _provider.setFocusedMonth(DateTime.now()); },
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text("Today", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textSecondary))),
        ),
        Container(width: 1, height: 20, color: context.borderPrimary),
        IconButton(icon: Icon(Icons.chevron_right, size: 18, color: context.textSecondary), onPressed: _provider.navigateNext, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32)),
      ]),
    );
  }

  Widget _viewDropdown() {
    String viewLabel = "Month view";
    switch (_provider.currentView) {
      case CalendarView.day: viewLabel = "Day view"; break;
      case CalendarView.week: viewLabel = "Week view"; break;
      case CalendarView.month: viewLabel = "Month view"; break;
      case CalendarView.year: viewLabel = "Year view"; break;
    }

    return PopupMenuButton<CalendarView>(
      color: context.bgPrimary,
      initialValue: _provider.currentView,
      onSelected: (CalendarView view) {
        _provider.setCurrentView(view);
      },
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      itemBuilder: (BuildContext context) => <PopupMenuEntry<CalendarView>>[
        PopupMenuItem<CalendarView>(value: CalendarView.day, child: Text("Day view", style: TextStyle(fontSize: 13, color: context.textPrimary))),
        PopupMenuItem<CalendarView>(value: CalendarView.week, child: Text("Week view", style: TextStyle(fontSize: 13, color: context.textPrimary))),
        PopupMenuItem<CalendarView>(value: CalendarView.month, child: Text("Month view", style: TextStyle(fontSize: 13, color: context.textPrimary))),
        PopupMenuItem<CalendarView>(value: CalendarView.year, child: Text("Year view", style: TextStyle(fontSize: 13, color: context.textPrimary))),
      ],
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: context.bgPrimary,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.borderSecondary),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(viewLabel, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textSecondary)),
            const SizedBox(width: 6),
            Icon(Icons.keyboard_arrow_down, size: 16, color: context.textMuted),
          ],
        ),
      ),
    );
  }

  Widget _moreDropdown() {
    return PopupMenuButton<String>(
      color: context.bgPrimary,
      onSelected: (String value) {
        if (value == 'import') {
          _showImportDialog();
        } else if (value == 'export') {
          _showExportDialog();
        }
      },
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: 'import',
          child: Row(
            children: [
              Icon(Icons.file_upload_outlined, size: 16, color: context.textSecondary),
              const SizedBox(width: 8),
              Text("Import ICS", style: TextStyle(fontSize: 13, color: context.textSecondary)),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'export',
          child: Row(
            children: [
              Icon(Icons.code, size: 16, color: context.textSecondary),
              const SizedBox(width: 8),
              Text("Export ICS", style: TextStyle(fontSize: 13, color: context.textSecondary)),
            ],
          ),
        ),
      ],
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: context.bgPrimary,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.borderSecondary),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("More", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textSecondary)),
            const SizedBox(width: 6),
            Icon(Icons.keyboard_arrow_down, size: 16, color: context.textMuted),
          ],
        ),
      ),
    );
  }

  Widget _addEventBtn() {
    return ElevatedButton(
      onPressed: _showAddEventDialog,
      style: ElevatedButton.styleFrom(
        backgroundColor: context.isDark ? const Color(0xFFFAF3F5) : const Color(0xFF8A2043),
        foregroundColor: context.isDark ? Colors.black : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        elevation: 0,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.add, size: 18, color: context.isDark ? Colors.black87 : Colors.white),
        const SizedBox(width: 6),
        Text("Add event", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: context.isDark ? Colors.black87 : Colors.white)),
      ]),
    );
  }
}

class _StaggeredCalendarText extends StatefulWidget {
  final ValueNotifier<bool> isHoveredNotifier;
  const _StaggeredCalendarText({required this.isHoveredNotifier});

  @override
  State<_StaggeredCalendarText> createState() => _StaggeredCalendarTextState();
}

class _StaggeredCalendarTextState extends State<_StaggeredCalendarText> {
  final String text = "Calendar";
  late List<bool> _letterHoverStates;
  bool _isAnimationComplete = false;

  @override
  void initState() {
    super.initState();
    _letterHoverStates = List.filled(text.length, widget.isHoveredNotifier.value);
    _isAnimationComplete = true; // Initially complete if not moving
    widget.isHoveredNotifier.addListener(_onHoverChange);
  }

  @override
  void dispose() {
    widget.isHoveredNotifier.removeListener(_onHoverChange);
    super.dispose();
  }

  void _onHoverChange() async {
    final hovered = widget.isHoveredNotifier.value;
    if (!mounted) return;
    setState(() {
      _isAnimationComplete = false;
    });

    for (int i = 0; i < text.length; i++) {
      int index = hovered ? i : (text.length - 1 - i);
      if (!mounted) return;
      setState(() {
        _letterHoverStates[index] = hovered;
      });
      await Future.delayed(const Duration(milliseconds: 25));
    }
    
    // Wait for the final letter's transition to finish
    await Future.delayed(const Duration(milliseconds: 300));
    
    if (mounted && widget.isHoveredNotifier.value == hovered) {
      setState(() {
        _isAnimationComplete = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 60,
      top: 23,
      child: IgnorePointer(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            ...List.generate(text.length, (index) {
              final isHovered = _letterHoverStates[index];
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                transform: Matrix4.translationValues(
                  isHovered ? 0 : 34, 
                  isHovered ? 10.5 : 0, 
                  0
                ),
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  style: TextStyle(
                    color: isHovered ? (context.isDark ? Colors.black87 : Colors.white) : context.textPrimary,
                    fontSize: isHovered ? 17 : 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                  child: Text(text[index]),
                ),
              );
            }),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              opacity: (_isAnimationComplete && !widget.isHoveredNotifier.value) ? 1.0 : 0.0,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                transform: Matrix4.translationValues(
                  widget.isHoveredNotifier.value ? 0 : 34, 
                  widget.isHoveredNotifier.value ? 10.5 : 0, 
                  0
                ),
                margin: const EdgeInsets.only(left: 8, bottom: 2),
                child: Image.asset(
                  'lib/datas/icons8-calendar.gif',
                  width: 24,
                  height: 24,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
