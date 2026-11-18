import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

/// Falls back to another account only when the service reports a daily limit.
Future<Response<String>> proxyCheckGet(
  Dio dio,
  String url,
  String keys, {
  required CancelToken cancelToken,
  required Duration timeout,
}) async {
  final accounts = keys
      .split(RegExp(r'[\s,;]+'))
      .where((key) => key.isNotEmpty)
      .toSet()
      .toList();
  if (accounts.isEmpty) accounts.add('');
  Response<String>? response;
  for (final key in accounts) {
    response = await dio
        .get<String>(
          url,
          queryParameters: key.isEmpty ? null : {'key': key},
          cancelToken: cancelToken,
          options: Options(
            followRedirects: false,
            responseType: ResponseType.plain,
            validateStatus: (_) => true,
            receiveTimeout: timeout,
          ),
        )
        .timeout(timeout);
    if (response.statusCode != HttpStatus.tooManyRequests) return response;
    try {
      final body = jsonDecode(response.data ?? '');
      final message = body is Map ? body['message'] : null;
      if (message is! String ||
          !RegExp(
            r'(daily|per day|queries exhausted)',
            caseSensitive: false,
          ).hasMatch(message)) {
        return response;
      }
    } on FormatException {
      return response;
    }
  }
  return response!;
}
