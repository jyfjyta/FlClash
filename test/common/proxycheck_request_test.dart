import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:fl_clash/common/proxycheck_request.dart';
import 'package:flutter_test/flutter_test.dart';

class _Adapter implements HttpClientAdapter {
  final urls = <Uri>[];
  final String message;
  _Adapter(this.message);
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    urls.add(options.uri);
    return urls.length == 1
        ? ResponseBody.fromString(
            '{"status":"denied","message":"$message"}',
            429,
          )
        : ResponseBody.fromString('{"status":"ok"}', 200);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('uses the next key on daily exhaustion', () async {
    final adapter = _Adapter('1,000 Free queries exhausted');
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(dio.close);
    final response = await proxyCheckGet(
      dio,
      'https://proxycheck.io/v3/1.1.1.1',
      'first\nsecond',
      cancelToken: CancelToken(),
      timeout: const Duration(seconds: 1),
    );
    expect(response.statusCode, 200);
    expect(adapter.urls.map((url) => url.queryParameters['key']), [
      'first',
      'second',
    ]);
  });
  test('does not rotate keys on per-second throttling', () async {
    final adapter = _Adapter('Too many requests per second');
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(dio.close);
    final response = await proxyCheckGet(
      dio,
      'https://proxycheck.io/v3/1.1.1.1',
      'first\nsecond',
      cancelToken: CancelToken(),
      timeout: const Duration(seconds: 1),
    );
    expect(response.statusCode, 429);
    expect(adapter.urls.length, 1);
  });
}
