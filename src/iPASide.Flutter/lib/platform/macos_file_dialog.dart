import 'dart:io';

import 'package:flutter/foundation.dart';

import 'windows_file_dialog.dart';

/// Process runner seam so tests can verify generated AppleScript commands
/// without invoking macOS `osascript`.
typedef OsascriptRunner = Future<ProcessResult> Function(
  String executable,
  List<String> arguments,
);

/// Native macOS Open / Save / Folder dialogs driven via `osascript`.
///
/// Using AppleScript's StandardAdditions (`choose file`, `choose folder`,
/// `choose file name`) avoids adding a native macOS plugin dependency while
/// still presenting standard AppKit sheets/panels with titles, extension
/// filters, multi-select, and suggested filenames.
abstract final class MacOsFileDialog {
  static Future<ProcessResult> _defaultRun(
    String executable,
    List<String> arguments,
  ) =>
      Process.run(executable, arguments);

  /// Shows a native Open File dialog. Returns empty list on cancel.
  static Future<List<String>> open({
    required String title,
    List<FileDialogFilter> filters = const <FileDialogFilter>[],
    bool allowMultiple = false,
    @visibleForTesting OsascriptRunner? runProcess,
  }) async {
    final String script = buildOpenScript(
      title: title,
      filters: filters,
      allowMultiple: allowMultiple,
    );
    final ProcessResult result = await (runProcess ?? _defaultRun)(
      'osascript',
      <String>['-e', script],
    );
    if (result.exitCode != 0) return const <String>[];
    return parseLines(result.stdout);
  }

  /// Shows a native Open Folder dialog. Returns null on cancel.
  static Future<String?> openFolder({
    required String title,
    @visibleForTesting OsascriptRunner? runProcess,
  }) async {
    final String script =
        'POSIX path of (choose folder with prompt "${_escape(title)}")';
    final ProcessResult result = await (runProcess ?? _defaultRun)(
      'osascript',
      <String>['-e', script],
    );
    if (result.exitCode != 0) return null;
    final List<String> lines = parseLines(result.stdout);
    return lines.isEmpty ? null : lines.first;
  }

  /// Shows a native Save File dialog. Returns null on cancel.
  static Future<String?> save({
    required String title,
    String? fileName,
    String? defaultExtension,
    @visibleForTesting OsascriptRunner? runProcess,
  }) async {
    final String script = buildSaveScript(
      title: title,
      fileName: fileName,
    );
    final ProcessResult result = await (runProcess ?? _defaultRun)(
      'osascript',
      <String>['-e', script],
    );
    if (result.exitCode != 0) return null;
    final List<String> lines = parseLines(result.stdout);
    if (lines.isEmpty) return null;

    var chosen = lines.first;
    if (defaultExtension != null && defaultExtension.isNotEmpty) {
      final suffix = '.$defaultExtension';
      if (!chosen.toLowerCase().endsWith(suffix.toLowerCase())) {
        chosen = '$chosen$suffix';
      }
    }
    return chosen;
  }

  @visibleForTesting
  static String buildOpenScript({
    required String title,
    List<FileDialogFilter> filters = const <FileDialogFilter>[],
    bool allowMultiple = false,
  }) {
    final List<String> extensions = extractExtensions(filters);
    final StringBuffer clause = StringBuffer(
      'choose file with prompt "${_escape(title)}"',
    );
    if (extensions.isNotEmpty) {
      final String types =
          extensions.map((String ext) => '"${_escape(ext)}"').join(', ');
      clause.write(' of type {$types}');
    }
    if (allowMultiple) {
      clause.write(' with multiple selections allowed');
      return '''
set chosenItems to ($clause)
set outputLines to {}
repeat with itemRef in chosenItems
  set end of outputLines to POSIX path of itemRef
end repeat
set AppleScript's text item delimiters to linefeed
return outputLines as text''';
    }
    return 'POSIX path of ($clause)';
  }

  @visibleForTesting
  static String buildSaveScript({
    required String title,
    String? fileName,
  }) {
    final StringBuffer clause = StringBuffer(
      'choose file name with prompt "${_escape(title)}"',
    );
    if (fileName != null && fileName.isNotEmpty) {
      clause.write(' default name "${_escape(fileName)}"');
    }
    return 'POSIX path of ($clause)';
  }

  /// Extracts lowercase bare extensions (e.g. `['deb', 'dylib']`) from
  /// Windows-style filter specs like `'*.deb;*.dylib'`, ignoring `'*.*'`.
  @visibleForTesting
  static List<String> extractExtensions(List<FileDialogFilter> filters) {
    final Set<String> out = <String>{};
    for (final FileDialogFilter filter in filters) {
      for (final String part in filter.spec.split(';')) {
        final String trimmed = part.trim();
        if (trimmed == '*.*' || trimmed == '*') continue;
        if (trimmed.startsWith('*.') && trimmed.length > 2) {
          out.add(trimmed.substring(2).toLowerCase());
        }
      }
    }
    return out.toList();
  }

  @visibleForTesting
  static List<String> parseLines(Object? stdout) {
    if (stdout is! String) return const <String>[];
    return stdout
        .split(RegExp(r'\r?\n'))
        .map((String line) => line.trim())
        .where((String line) => line.isNotEmpty)
        .toList();
  }

  static String _escape(String value) =>
      value.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
}
