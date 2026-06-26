import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/ics_event.dart';
import '../providers/calendar_provider.dart';
import '../theme/app_theme.dart';
import '../utils/download_helper.dart';

class AddEventDialog extends StatefulWidget {
  final CalendarProvider provider;
  final IcsEvent? event;
  final DateTime? initialDate;
  final TimeOfDay? initialTime;
  const AddEventDialog({super.key, required this.provider, this.event, this.initialDate, this.initialTime});

  @override
  State<AddEventDialog> createState() => _AddEventDialogState();
}

class _AddEventDialogState extends State<AddEventDialog> {
  final _formKey = GlobalKey<FormState>();
  final _summaryController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();

  DateTime _startDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  DateTime _endDate = DateTime.now();
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);

  String _selectedCategory = 'Meeting';
  String _recurrence = 'NONE';
  final int _interval = 1;

  final List<String> _categories = ['Purple', 'Meeting', 'Holiday', 'Personal', 'Work', 'Event'];
  final List<Map<String, String>> _recurrences = [
    {'label': 'Does not repeat', 'value': 'NONE'},
    {'label': 'Daily', 'value': 'DAILY'},
    {'label': 'Weekly', 'value': 'WEEKLY'},
    {'label': 'Monthly', 'value': 'MONTHLY'},
    {'label': 'Yearly', 'value': 'YEARLY'},
  ];

  @override
  void initState() {
    super.initState();
    if (widget.event != null) {
      final e = widget.event!;
      _summaryController.text = e.summary;
      _locationController.text = e.location;
      _descriptionController.text = e.description;
      _startDate = e.dtStart;
      _startTime = TimeOfDay.fromDateTime(e.dtStart);
      _endDate = e.dtEnd;
      _endTime = TimeOfDay.fromDateTime(e.dtEnd);
      _selectedCategory = e.category;
      if (e.rawRrule != null) {
        if (e.rawRrule!.contains('DAILY')) _recurrence = 'DAILY';
        else if (e.rawRrule!.contains('WEEKLY')) _recurrence = 'WEEKLY';
        else if (e.rawRrule!.contains('MONTHLY')) _recurrence = 'MONTHLY';
        else if (e.rawRrule!.contains('YEARLY')) _recurrence = 'YEARLY';
        else _recurrence = 'NONE';
      }
    } else {
      _startDate = widget.initialDate ?? widget.provider.selectedDate;
      _endDate = widget.initialDate ?? widget.provider.selectedDate;
      if (widget.initialTime != null) {
        _startTime = widget.initialTime!;
        _endTime = TimeOfDay(hour: (widget.initialTime!.hour + 1) % 24, minute: widget.initialTime!.minute);
      }
    }
  }

  @override
  void dispose() {
    _summaryController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) => _datePickerTheme(child!),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      });
    }
  }

  Future<void> _selectEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate,
      firstDate: _startDate,
      lastDate: DateTime(2030),
      builder: (context, child) => _datePickerTheme(child!),
    );
    if (picked != null) {
      setState(() {
        _endDate = picked;
      });
    }
  }

  Future<void> _selectStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
      builder: (context, child) => _timePickerTheme(child!),
    );
    if (picked != null) {
      setState(() {
        _startTime = picked;
        // Adjust end time to be at least 1 hour later if it was equal or earlier
        if (_startDate == _endDate) {
          final startMinutes = _startTime.hour * 60 + _startTime.minute;
          final endMinutes = _endTime.hour * 60 + _endTime.minute;
          if (endMinutes <= startMinutes) {
            _endTime = TimeOfDay(
              hour: (_startTime.hour + 1) % 24,
              minute: _startTime.minute,
            );
          }
        }
      });
    }
  }

  Future<void> _selectEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime,
      builder: (context, child) => _timePickerTheme(child!),
    );
    if (picked != null) {
      setState(() {
        _endTime = picked;
      });
    }
  }

  Widget _datePickerTheme(Widget child) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: context.isDark ? const ColorScheme.dark(
          primary: Color(0xFF9E77ED),
          onPrimary: Colors.white,
          surface: Color(0xFF1D2939),
          onSurface: Color(0xFFF9FAFB),
        ) : const ColorScheme.light(
          primary: Color(0xFF7F56D9),
          onPrimary: Colors.white,
          onSurface: Color(0xFF101828),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: context.accentPrimary),
        ),
      ),
      child: child,
    );
  }

  Widget _timePickerTheme(Widget child) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: context.isDark ? const ColorScheme.dark(
          primary: Color(0xFF9E77ED),
          onPrimary: Colors.white,
          surface: Color(0xFF1D2939),
          onSurface: Color(0xFFF9FAFB),
        ) : const ColorScheme.light(
          primary: Color(0xFF7F56D9),
          onPrimary: Colors.white,
          onSurface: Color(0xFF101828),
        ),
      ),
      child: child,
    );
  }

  void _saveEvent() {
    if (!_formKey.currentState!.validate()) return;

    final startDateTime = DateTime(
      _startDate.year,
      _startDate.month,
      _startDate.day,
      _startTime.hour,
      _startTime.minute,
    );
    final endDateTime = DateTime(
      _endDate.year,
      _endDate.month,
      _endDate.day,
      _endTime.hour,
      _endTime.minute,
    );

    if (endDateTime.isBefore(startDateTime)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("End date/time must be after start date/time.", style: TextStyle(color: Colors.white)),
          backgroundColor: context.accentRed,
        ),
      );
      return;
    }

    // Build RRULE if recurrence selected
    String? rrule;
    if (_recurrence != 'NONE') {
      rrule = 'FREQ=$_recurrence;INTERVAL=$_interval';
      // Append UNTIL date far in the future
      final untilDate = startDateTime.add(const Duration(days: 365));
      final formattedUntil = '${untilDate.year}${untilDate.month.toString().padLeft(2, '0')}${untilDate.day.toString().padLeft(2, '0')}T235959Z';
      rrule += ';UNTIL=$formattedUntil';
    }

    final newEvent = IcsEvent(
      uid: widget.event?.uid ?? 'event_${DateTime.now().millisecondsSinceEpoch}@untitled.ui',
      summary: _summaryController.text.trim(),
      description: _descriptionController.text.trim(),
      location: _locationController.text.trim(),
      dtStart: startDateTime,
      dtEnd: endDateTime,
      rawRrule: rrule,
    );

    if (widget.event != null) {
      widget.provider.deleteEvent(widget.event!.uid);
      widget.provider.addEvent(newEvent);
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Successfully updated event: ${newEvent.summary}", style: const TextStyle(color: Colors.white)),
          backgroundColor: context.isDark ? const Color(0xFF12B76A) : const Color(0xFF027A48),
        ),
      );
    } else {
      widget.provider.addEvent(newEvent);
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Successfully created event: ${newEvent.summary}", style: const TextStyle(color: Colors.white)),
          backgroundColor: context.isDark ? const Color(0xFF12B76A) : const Color(0xFF027A48),
        ),
      );
    }
  }

  void _exportEvent() {
    final sb = StringBuffer();
    sb.writeln('BEGIN:VCALENDAR');
    sb.writeln('VERSION:2.0');
    sb.writeln('PRODID:-//Untitled UI//Calendar ICS Generator//EN');
    sb.write(widget.event!.toIcsString());
    sb.writeln('END:VCALENDAR');
    
    final text = sb.toString();
    downloadIcsFile(text, "${widget.event!.summary.replaceAll(' ', '_')}.ics");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Downloaded ${widget.event!.summary}.ics successfully!", style: const TextStyle(color: Colors.white)),
        backgroundColor: context.isDark ? const Color(0xFF12B76A) : const Color(0xFF027A48),
      ),
    );
  }

  void _deleteEvent() {
    widget.provider.deleteEvent(widget.event!.uid);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Deleted: ${widget.event!.summary}", style: const TextStyle(color: Colors.white)),
        backgroundColor: context.accentRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.bgPrimary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.borderPrimary),
      ),
      padding: const EdgeInsets.all(24),
      child: widget.event != null ? _buildReadOnlyView() : _buildEditView(),
    );
  }

  Widget _buildReadOnlyView() {
    final e = widget.event!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Event Details",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: context.textPrimary),
            ),
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.delete_outline, size: 18, color: context.accentRed),
                  tooltip: "Delete event",
                  onPressed: _deleteEvent,
                ),
                IconButton(
                  icon: Icon(Icons.close, size: 18, color: context.textMuted),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          e.summary,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: context.textPrimary),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(Icons.calendar_today_outlined, size: 16, color: context.textMuted),
            const SizedBox(width: 8),
            Text(
              DateFormat('MMM d, yyyy').format(e.dtStart),
              style: TextStyle(fontSize: 14, color: context.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(Icons.access_time, size: 16, color: context.textMuted),
            const SizedBox(width: 8),
            Text(
              '${DateFormat('h:mm a').format(e.dtStart)} - ${DateFormat('h:mm a').format(e.dtEnd)}',
              style: TextStyle(fontSize: 14, color: context.textSecondary),
            ),
          ],
        ),
        if (e.location.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 16, color: context.textMuted),
              const SizedBox(width: 8),
              Text(e.location, style: TextStyle(fontSize: 14, color: context.textSecondary)),
            ],
          ),
        ],
        if (e.description.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text("Description", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: context.textSecondary)),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.bgSecondary,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: context.borderSecondary),
            ),
            child: Text(e.description, style: TextStyle(fontSize: 14, color: context.textBody)),
          ),
        ],
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton.icon(
              onPressed: _exportEvent,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: context.borderSecondary),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              icon: Icon(Icons.download, size: 16, color: context.textSecondary),
              label: Text(
                "Download ICS",
                style: TextStyle(color: context.textSecondary, fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEditView() {
    return Form(
      key: _formKey,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Create Event",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, size: 18, color: context.textMuted),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              "Add details to generate this event's ICS configuration.",
              style: TextStyle(fontSize: 13, color: context.textMuted),
            ),
            const SizedBox(height: 20),

            // Title
            Text(
              "Title",
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: context.textSecondary),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _summaryController,
              validator: (val) => val == null || val.trim().isEmpty ? "Title is required" : null,
              style: TextStyle(color: context.textPrimary, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'e.g. Design review meeting',
                hintStyle: TextStyle(color: context.textBody, fontSize: 13),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: context.borderSecondary),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: context.borderSecondary),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: context.accentPrimary, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Date/Time Start & End in Row
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Starts",
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: context.textSecondary),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _selectStartDate,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            border: Border.all(color: context.borderSecondary),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                DateFormat('MMM d, yyyy').format(_startDate),
                                style: TextStyle(fontSize: 13, color: context.textSecondary),
                              ),
                              Icon(Icons.calendar_today_outlined, size: 14, color: context.textMuted),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Start Time",
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: context.textSecondary),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _selectStartTime,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            border: Border.all(color: context.borderSecondary),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _startTime.format(context),
                                style: TextStyle(fontSize: 13, color: context.textSecondary),
                              ),
                              Icon(Icons.access_time, size: 14, color: context.textMuted),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Ends",
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: context.textSecondary),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _selectEndDate,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            border: Border.all(color: context.borderSecondary),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                DateFormat('MMM d, yyyy').format(_endDate),
                                style: TextStyle(fontSize: 13, color: context.textSecondary),
                              ),
                              Icon(Icons.calendar_today_outlined, size: 14, color: context.textMuted),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "End Time",
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: context.textSecondary),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _selectEndTime,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            border: Border.all(color: context.borderSecondary),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _endTime.format(context),
                                style: TextStyle(fontSize: 13, color: context.textSecondary),
                              ),
                              Icon(Icons.access_time, size: 14, color: context.textMuted),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Location
            Text(
              "Location",
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: context.textSecondary),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _locationController,
              style: TextStyle(color: context.textPrimary, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'e.g. Google Meet or Conference Room A',
                hintStyle: TextStyle(color: context.textBody, fontSize: 13),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: context.borderSecondary),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: context.borderSecondary),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: context.accentPrimary, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Category & Recurrence
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Category",
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: context.textSecondary),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          border: Border.all(color: context.borderSecondary),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            dropdownColor: context.bgPrimary,
                            value: _selectedCategory,
                            isExpanded: true,
                            style: TextStyle(fontSize: 13, color: context.textSecondary),
                            onChanged: (val) {
                              if (val != null) setState(() => _selectedCategory = val);
                            },
                            items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Recurrence",
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: context.textSecondary),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          border: Border.all(color: context.borderSecondary),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            dropdownColor: context.bgPrimary,
                            value: _recurrence,
                            isExpanded: true,
                            style: TextStyle(fontSize: 13, color: context.textSecondary),
                            onChanged: (val) {
                              if (val != null) setState(() => _recurrence = val);
                            },
                            items: _recurrences.map((r) => DropdownMenuItem(value: r['value']!, child: Text(r['label']!))).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Description
            Text(
              "Description",
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: context.textSecondary),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              style: TextStyle(color: context.textPrimary, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Enter notes or links...',
                hintStyle: TextStyle(color: context.textBody, fontSize: 13),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: context.borderSecondary),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: context.borderSecondary),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: context.accentPrimary, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: context.borderSecondary),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                  child: Text(
                    "Cancel",
                    style: TextStyle(color: context.textSecondary, fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _saveEvent,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.accentPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  ),
                  child: const Text(
                    "Create Event",
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}
