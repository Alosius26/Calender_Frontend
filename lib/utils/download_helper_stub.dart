import 'package:flutter/services.dart';

void downloadIcsFile(String text, String filename) {
  Clipboard.setData(ClipboardData(text: text));
}
