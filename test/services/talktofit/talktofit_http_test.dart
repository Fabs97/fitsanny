import 'dart:convert';
import 'dart:io';

import 'package:fitsanny/services/talktofit/talktofit_download_service.dart';
import 'package:fitsanny/services/talktofit/talktofit_http.dart';
import 'package:flutter_test/flutter_test.dart';

/// The upstream host (raw.githubusercontent.com) sends `catalog.json` gzipped:
/// `Content-Encoding: gzip` and a `Content-Length` of the compressed bytes. The
/// `dart:io` client decompresses the body but keeps that header, so the length
/// is smaller than what the stream delivers.
void main() {
  late HttpServer server;
  late Directory cache;
  late List<int> catalog;

  setUp(() async {
    cache = Directory.systemTemp.createTempSync('ttf-http-test');
    // Compressible, so the gzip size is far below the plain size.
    catalog = utf8.encode('[${List.filled(500, '{"id":"squat"}').join(',')}]');
    final gzipped = gzip.encode(catalog);
    expect(gzipped.length, lessThan(catalog.length));

    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) {
      final wantsGzip =
          request.headers
              .value(HttpHeaders.acceptEncodingHeader)
              ?.contains('gzip') ??
          false;
      final response = request.response;
      if (wantsGzip) {
        response.headers.set(HttpHeaders.contentEncodingHeader, 'gzip');
        response.headers.contentLength = gzipped.length;
        response.add(gzipped);
      } else {
        response.headers.contentLength = catalog.length;
        response.add(catalog);
      }
      response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
    cache.deleteSync(recursive: true);
  });

  Uri url() => Uri.parse('http://127.0.0.1:${server.port}/catalog.json');

  test(
    'a gzip response does not announce a length the body cannot match',
    () async {
      final client = DartIoTalkToFitHttpClient();
      addTearDown(client.close);

      final response = await client.get(url());
      final received = await response.body.fold<int>(
        0,
        (sum, chunk) => sum + chunk.length,
      );

      expect(received, catalog.length);
      expect(response.contentLength, isNull);
    },
  );

  test('the downloader stores a gzip catalog instead of failing', () async {
    final client = DartIoTalkToFitHttpClient();
    addTearDown(client.close);
    final service = TalkToFitDownloadService(
      cacheRoot: cache,
      httpClient: client,
      baseUrl: Uri.parse('http://127.0.0.1:${server.port}/'),
    );

    // Only catalog.json exists on this server; the clip is the next file and
    // its 200 body is not a clip. What matters is that the catalog, the first
    // file, is not rejected as incomplete.
    final result = await service.open('squat', TalkToFitBody.male).result;

    expect(result, isA<TalkToFitFailedOpen>());
    expect(
      (result as TalkToFitFailedOpen).error.message,
      isNot(contains('catalog.json')),
    );
    expect(
      File('${service.dataDirectory.path}/catalog.json').readAsBytesSync(),
      catalog,
    );
  });
}
