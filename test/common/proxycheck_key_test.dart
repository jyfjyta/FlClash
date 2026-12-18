import 'package:fl_clash/common/ip_quality.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('macOS keeps the user key file under HOME', () {
    expect(
      proxyCheckUserKeyPath('macos', {'HOME': '/Users/apple'}),
      '/Users/apple/.config/flclash/proxycheck.key',
    );
  });

  test('Windows keeps the user key file under USERPROFILE', () {
    expect(
      proxyCheckUserKeyPath('windows', {'USERPROFILE': r'C:\Users\apple'}),
      r'C:\Users\apple\.config\flclash\proxycheck.key',
    );
    expect(
      proxyCheckBundledKeyPath('windows', r'C:\FlClash\FlClash.exe'),
      r'C:\FlClash\proxycheck.key',
    );
  });

  test('environment key wins over stored files', () async {
    final value = await readDesktopProxyCheckKey(
      environment: {'PROXYCHECK_API_KEY': 'from-env'},
      operatingSystem: 'windows',
      executablePath: r'C:\FlClash\FlClash.exe',
      readFile: (_) async => 'from-file',
    );
    expect(value, 'from-env');
  });

  test('Windows uses the key shipped beside the executable', () async {
    final value = await readDesktopProxyCheckKey(
      environment: {'USERPROFILE': r'C:\Users\apple'},
      operatingSystem: 'windows',
      executablePath: r'C:\FlClash\FlClash.exe',
      readFile: (path) async =>
          path == r'C:\FlClash\proxycheck.key' ? 'first,second' : null,
    );
    expect(value, 'first,second');
  });

  test('a saved Windows key overrides the shipped file', () async {
    final value = await readDesktopProxyCheckKey(
      environment: {'USERPROFILE': r'C:\Users\apple'},
      operatingSystem: 'windows',
      executablePath: r'C:\FlClash\FlClash.exe',
      readFile: (path) async => path.endsWith(r'proxycheck.key')
          ? path.contains('.config')
                ? 'saved'
                : 'shipped'
          : null,
    );
    expect(value, 'saved');
  });
}
