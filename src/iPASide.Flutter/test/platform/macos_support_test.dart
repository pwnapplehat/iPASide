import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ipaside/engine/engine_locator.dart';
import 'package:ipaside/platform/background_refresh_scheduler.dart';
import 'package:ipaside/platform/macos_file_dialog.dart';
import 'package:ipaside/platform/windows_file_dialog.dart';
import 'package:ipaside/services/update_planner.dart';

void main() {
  group('EngineLocator macOS .app bundle', () {
    test('resolves Contents/Resources/engine/python/bin/python3 from Contents/MacOS', () {
      final Directory temp = Directory.systemTemp.createTempSync('ipaside_mac_');
      addTearDown(() => temp.deleteSync(recursive: true));

      final Directory macOsDir = Directory('${temp.path}/iPASide.app/Contents/MacOS')
        ..createSync(recursive: true);
      final File bundledPython = File(
        '${temp.path}/iPASide.app/Contents/Resources/engine/python/bin/python3',
      )..createSync(recursive: true);

      final EngineLocator locator = EngineLocator(
        environment: const <String, String>{},
        baseDirectory: macOsDir.path,
        isWindows: false,
      );

      final EngineLaunchSpec spec = locator.resolve();
      expect(
        spec.fileName.replaceAll(r'\', '/'),
        bundledPython.path.replaceAll(r'\', '/'),
      );
      expect(spec.prefixArgs, contains('ipaside_engine'));
      expect(spec.workingDirectory, isNull);
    });
  });

  group('MacOsFileDialog', () {
    test('extractExtensions skips wildcards and normalizes case', () {
      final List<String> exts = MacOsFileDialog.extractExtensions(const <FileDialogFilter>[
        FileDialogFilter(label: 'Tweaks', spec: '*.DEB;*.dylib'),
        FileDialogFilter.allFiles,
      ]);
      expect(exts, <String>['deb', 'dylib']);
    });

    test('buildOpenScript includes prompt, types, and multiple selections', () {
      final String script = MacOsFileDialog.buildOpenScript(
        title: 'Add tweaks',
        filters: const <FileDialogFilter>[
          FileDialogFilter(label: 'Tweaks', spec: '*.deb;*.dylib'),
        ],
        allowMultiple: true,
      );
      expect(script, contains('choose file with prompt "Add tweaks"'));
      expect(script, contains('of type {"deb", "dylib"}'));
      expect(script, contains('with multiple selections allowed'));
    });

    test('save appends defaultExtension when omitted and returns null on cancel', () async {
      final String? saved = await MacOsFileDialog.save(
        title: 'Export unsigned IPA',
        fileName: 'MyApp.ipa',
        defaultExtension: 'ipa',
        runProcess: (_, _) async => ProcessResult(1, 0, '/Users/test/Desktop/MyApp\n', ''),
      );
      expect(saved, '/Users/test/Desktop/MyApp.ipa');

      final String? cancelled = await MacOsFileDialog.save(
        title: 'Export unsigned IPA',
        runProcess: (_, _) async => ProcessResult(1, 1, '', 'User canceled. (-128)'),
      );
      expect(cancelled, isNull);
    });
  });

  group('MacOsBackgroundRefreshScheduler', () {
    test('generates valid LaunchAgent plist with XML escaping', () {
      final String xml = MacOsBackgroundRefreshScheduler.launchAgentPlistXml(
        '/Applications/iPASide & Dev.app/Contents/MacOS/iPASide',
      );
      expect(xml, contains('<string>com.ipaside.autorefresh</string>'));
      expect(
        xml,
        contains('<string>/Applications/iPASide &amp; Dev.app/Contents/MacOS/iPASide</string>'),
      );
      expect(xml, contains('<string>--auto-refresh</string>'));
    });
  });

  group('UpdatePlanner macOS DMG selection', () {
    final String releaseJson = jsonEncode(<String, Object>{
      'tag_name': 'v1.3.0',
      'html_url': 'https://github.com/pwnapplehat/iPASide/releases/tag/v1.3.0',
      'assets': <Map<String, String>>[
        <String, String>{
          'name': 'iPASide-1.3.0-Setup.exe',
          'browser_download_url': 'https://example.com/iPASide-1.3.0-Setup.exe',
        },
        <String, String>{
          'name': 'iPASide-1.3.0-macos-arm64.dmg',
          'browser_download_url': 'https://example.com/iPASide-1.3.0-macos-arm64.dmg',
        },
        <String, String>{
          'name': 'iPASide-1.3.0-macos-x86_64.dmg',
          'browser_download_url': 'https://example.com/iPASide-1.3.0-macos-x86_64.dmg',
        },
        <String, String>{
          'name': 'SHA256SUMS.txt',
          'browser_download_url': 'https://example.com/SHA256SUMS.txt',
        },
      ],
    });

    test('picks arm64 dmg on Apple Silicon', () {
      final ReleaseInfo info = UpdatePlanner.parseRelease(
        releaseJson,
        arch: 'arm64',
        isMacOS: true,
      );
      expect(info.setupName, 'iPASide-1.3.0-macos-arm64.dmg');
      expect(info.sumsUrl, 'https://example.com/SHA256SUMS.txt');
    });

    test('picks x86_64 dmg on Intel Mac', () {
      final ReleaseInfo info = UpdatePlanner.parseRelease(
        releaseJson,
        arch: 'x64',
        isMacOS: true,
      );
      expect(info.setupName, 'iPASide-1.3.0-macos-x86_64.dmg');
    });
  });
}
