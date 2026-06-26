import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../providers/calendar_provider.dart';
import '../theme/app_theme.dart';
import '../utils/download_helper.dart';

class IcsExportPanel extends StatefulWidget {
  final CalendarProvider provider;
  const IcsExportPanel({super.key, required this.provider});

  @override
  State<IcsExportPanel> createState() => _IcsExportPanelState();
}

class _IcsExportPanelState extends State<IcsExportPanel> {
  bool _copied = false;

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _downloadIcs(String text) {
    downloadIcsFile(text, "calendar_events.ics");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text("ICS file downloaded successfully!", style: TextStyle(color: Colors.white)),
        backgroundColor: context.isDark ? const Color(0xFF12B76A) : const Color(0xFF027A48),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final icsContent = widget.provider.generateIcsString();

    return Container(
      decoration: BoxDecoration(
        color: context.bgPrimary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.borderPrimary),
      ),
      padding: const EdgeInsets.all(24),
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
                  "Export Calendar (.ics)",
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
              "Here is the standard iCalendar configuration generated for all active events. You can import this into Google Calendar, Outlook, or Apple Calendar.",
              style: TextStyle(fontSize: 13, color: context.textMuted),
            ),
            const SizedBox(height: 20),

            // Monospace block
            Text(
              "Generated ICS Data",
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: context.textSecondary),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              height: 220,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.bgSecondary,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: context.borderPrimary),
              ),
              child: SelectableText(
                icsContent,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  color: context.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _copyToClipboard(icsContent),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: context.borderSecondary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: Icon(
                      _copied ? Icons.check : Icons.copy,
                      size: 16,
                      color: _copied ? (context.isDark ? const Color(0xFF32D583) : const Color(0xFF027A48)) : context.textSecondary,
                    ),
                    label: Text(
                      _copied ? "Copied!" : "Copy",
                      style: TextStyle(
                        color: _copied ? (context.isDark ? const Color(0xFF32D583) : const Color(0xFF027A48)) : context.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _downloadIcs(icsContent),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.accentPrimary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.download, size: 16),
                    label: const Text(
                      "Download .ics",
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
