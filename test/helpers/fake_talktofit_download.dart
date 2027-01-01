import 'dart:async';

import 'package:fitsanny/services/talktofit/talktofit_download_service.dart';
import 'package:mocktail/mocktail.dart';

/// One scripted [TalkToFitDownload]: the test pushes states with [emit].
class FakeDownload implements TalkToFitDownload {
  FakeDownload(this.exerciseId, this.body);

  @override
  final String exerciseId;
  @override
  final TalkToFitBody body;

  final _controller = StreamController<TalkToFitState>();
  var cancelled = false;

  @override
  Stream<TalkToFitState> get states => _controller.stream;

  @override
  Future<TalkToFitState?> get result async => null;

  /// Pushes a state, as the service would.
  void emit(TalkToFitState state) {
    if (!_controller.isClosed) _controller.add(state);
  }

  @override
  Future<void> cancel() async {
    cancelled = true;
    await _controller.close();
  }
}

class MockDownloadService extends Mock implements TalkToFitDownloadService {}

/// A download service whose every [open] returns a [FakeDownload] the test
/// can drive. Keeps them all in [downloads].
class FakeDownloadService {
  FakeDownloadService() : service = MockDownloadService() {
    registerFallbackValue(TalkToFitBody.female);
    when(() => service.open(any(), any())).thenAnswer((invocation) {
      final download = FakeDownload(
        invocation.positionalArguments[0] as String,
        invocation.positionalArguments[1] as TalkToFitBody,
      );
      downloads.add(download);
      return download;
    });
  }

  final MockDownloadService service;
  final downloads = <FakeDownload>[];

  FakeDownload get last => downloads.last;
}
