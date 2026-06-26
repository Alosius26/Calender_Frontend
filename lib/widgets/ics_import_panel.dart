import 'package:flutter/material.dart';
import '../providers/calendar_provider.dart';
import '../theme/app_theme.dart';

class IcsImportPanel extends StatefulWidget {
  final CalendarProvider provider;
  const IcsImportPanel({super.key, required this.provider});

  @override
  State<IcsImportPanel> createState() => _IcsImportPanelState();
}

class _IcsImportPanelState extends State<IcsImportPanel> {
  final _controller = TextEditingController();

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: context.bgPrimary, borderRadius: BorderRadius.circular(12), border: Border.all(color: context.borderPrimary)),
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text("Import Calendar", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: context.textPrimary)),
          IconButton(icon: Icon(Icons.close, size: 18, color: context.textMuted), onPressed: () => Navigator.pop(context)),
        ]),
        const SizedBox(height: 4),
        Text("Load a sample calendar or paste your own ICS data.", style: TextStyle(fontSize: 13, color: context.textMuted)),
        const SizedBox(height: 20),
        // Sample buttons
        Text("Quick Load Samples", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: context.textSecondary)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _sampleButton(context, "💼 Work & Sprints", 'work', context.isDark ? const Color(0xFF0B254E) : const Color(0xFFEFF8FF), context.isDark ? const Color(0xFF84CAFF) : const Color(0xFF175CD3)),
          _sampleButton(context, "🎉 Global Holidays", 'holidays', context.isDark ? const Color(0xFF052B18) : const Color(0xFFECFDF3), context.isDark ? const Color(0xFF6CE9A6) : const Color(0xFF027A48)),
          _sampleButton(context, "🏃 Personal Goals", 'personal', context.isDark ? const Color(0xFF421E06) : const Color(0xFFFFFAEB), context.isDark ? const Color(0xFFFEC84B) : const Color(0xFFB54708)),
        ]),
        const SizedBox(height: 20),
        // Paste area
        Text("Or paste ICS content:", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: context.textSecondary)),
        const SizedBox(height: 8),
        TextField(
          controller: _controller, maxLines: 8,
          style: TextStyle(fontSize: 12, fontFamily: 'monospace', color: context.textPrimary),
          decoration: InputDecoration(
            hintText: 'BEGIN:VCALENDAR\nVERSION:2.0\nBEGIN:VEVENT\n...', hintStyle: TextStyle(color: context.textMuted),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: context.borderSecondary)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: context.borderSecondary)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: context.accentPrimary)),
          ),
        ),
        if (widget.provider.parseError != null) Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(widget.provider.parseError!, style: TextStyle(color: context.accentRed, fontSize: 12)),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () { if (_controller.text.trim().isNotEmpty) { widget.provider.loadIcsText(_controller.text.trim()); if (widget.provider.parseError == null) Navigator.pop(context); } },
            style: ElevatedButton.styleFrom(backgroundColor: context.accentPrimary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), elevation: 0),
            child: const Text("Import ICS", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(height: 8),
        Center(child: Text("Active: ${widget.provider.currentSourceName} • ${widget.provider.events.length} events", style: TextStyle(fontSize: 11, color: context.textMuted))),
      ])),
    );
  }

  Widget _sampleButton(BuildContext context, String label, String key, Color bg, Color fg) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () { widget.provider.loadSample(key); Navigator.pop(context); },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: fg.withAlpha(60))),
        child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
      ),
    );
  }
}
