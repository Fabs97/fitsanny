import 'dart:async';
import 'dart:io';

/// One HTTP response as the TalkToFit downloader sees it.
class TalkToFitHttpResponse {
  const TalkToFitHttpResponse({
    required this.statusCode,
    required this.body,
    this.contentLength,
  });

  final int statusCode;

  /// Size announced by the server, or null when it is not known (chunked or
  /// compressed responses).
  final int? contentLength;

  /// Cancelling the subscription to this stream must abort the transfer.
  final Stream<List<int>> body;
}

/// The only network surface of the downloader, so tests can replace it with a
/// fake and never touch the real network.
abstract interface class TalkToFitHttpClient {
  Future<TalkToFitHttpResponse> get(Uri url);

  void close();
}

/// [TalkToFitHttpClient] backed by `dart:io`. No new dependency.
class DartIoTalkToFitHttpClient implements TalkToFitHttpClient {
  DartIoTalkToFitHttpClient({
    Duration connectionTimeout = const Duration(seconds: 15),
  }) : _client = HttpClient()..connectionTimeout = connectionTimeout;

  final HttpClient _client;

  @override
  Future<TalkToFitHttpResponse> get(Uri url) async {
    final request = await _client.getUrl(url);
    final response = await request.close();
    // The header names the bytes on the wire. When the client decompresses on
    // the fly (gzip from raw.githubusercontent.com), the body is longer than
    // that, so the length says nothing about what the stream delivers.
    final decompressed =
        response.compressionState ==
        HttpClientResponseCompressionState.decompressed;
    return TalkToFitHttpResponse(
      statusCode: response.statusCode,
      // -1 means unknown.
      contentLength: !decompressed && response.contentLength >= 0
          ? response.contentLength
          : null,
      body: response,
    );
  }

  @override
  void close() => _client.close(force: true);
}
