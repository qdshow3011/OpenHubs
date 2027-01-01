import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:shtong/common/common.dart';
import 'package:shtong/common/release_asset.dart';
import 'package:shtong/common/release_version.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/xboard/v018_logic.dart' as v018;
import 'package:shtong/plugins/app.dart';
import 'package:shtong/state.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' show join;

class Request {
  late final Dio dio;
  late final Dio _clashDio;

  /// Refuses an untrusted certificate even with the certificate check turned
  /// off, because what it fetches is installed, on Windows as administrator.
  @visibleForTesting
  late final Dio releaseDio;
  String? userAgent;

  ProviderReader? _read;

  void attach(ProviderReader read) {
    _read = read;
  }

  Request() {
    dio = Dio(BaseOptions(headers: {'User-Agent': browserUa}));
    _clashDio = Dio();
    releaseDio = Dio(BaseOptions(headers: {'User-Agent': browserUa}));
    _installAdapters();
  }

  void _installAdapters() {
    dio.httpClientAdapter = IOHttpClientAdapter();
    _clashDio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient();
        client.findProxy = (Uri uri) {
          client.userAgent = globalState.ua;
          return _findProxy(uri);
        };
        return client;
      },
    );
    releaseDio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        return HttpClient()
          ..badCertificateCallback = ((_, _, _) => false)
          ..findProxy = _findProxy;
      },
    );
  }

  /// IOHttpClientAdapter caches the HttpClient it first creates, so a client
  /// created under one HttpOverrides (e.g. the test binding's 400 mock)
  /// keeps answering after the override is lifted or restored. Tests that
  /// lift the override for real loopback traffic reset the adapters on both
  /// sides so no cached client leaks into another test file.
  @visibleForTesting
  void resetHttpClientsForTesting() => _installAdapters();

  String _findProxy(Uri uri) {
    final read = _read;
    if (read == null) {
      return 'DIRECT';
    }
    return ShtongHttpOverrides.findProxyForReader(read, uri);
  }

  Future<Response<T>> _download<T>(String url, ResponseType responseType) {
    final target = downloadTarget(url);
    final cancelToken = CancelToken();
    return _clashDio
        .getUri<T>(
          target.uri,
          options: Options(responseType: responseType, headers: target.headers),
          cancelToken: cancelToken,
        )
        .timeout(
          downloadTimeoutDuration,
          onTimeout: () {
            cancelToken.cancel();
            throw DioException.receiveTimeout(
              timeout: downloadTimeoutDuration,
              requestOptions: RequestOptions(path: url),
            );
          },
        );
  }

  /// Download with official-domain fallback (v0.2.18): connection
  /// failures and HTTP 502/503/504 on an official host retry the
  /// other official hosts, api2 first; a single-host failure is
  /// debug, only the final failure is one warning summary. Custom
  /// hosts never fall back. The caller keeps the old subscription.
  Future<Response<T>> _downloadWithFallback<T>(
    String label,
    String url,
    ResponseType responseType,
  ) async {
    final candidates = v018.officialFallbackUrls(url);
    Object? lastError;
    for (var attempt = 0; attempt < candidates.length; attempt++) {
      final candidate = candidates[attempt];
      try {
        return await _download<T>(candidate, responseType);
      } catch (e) {
        lastError = e;
        final host = Uri.tryParse(candidate)?.host ?? '';
        final retryable = isRetryableDownloadFailure(e);
        final isLast = attempt == candidates.length - 1;
        if (retryable && !isLast) {
          commonPrint.log(
            '$label retry host=$host stage=${downloadStageOf(e)} '
            'attempt=${attempt + 1}/${candidates.length}',
            logLevel: LogLevel.debug,
          );
          continue;
        }
        commonPrint.log(
          '$label failed host=$host stage=${downloadStageOf(e)} '
          'attempt=${attempt + 1}/${candidates.length} '
          '${compactError(e)}',
          logLevel: LogLevel.warning,
        );
        rethrow;
      }
    }
    throw StateError('$label failed on every official host: $lastError');
  }

  Future<Response<Uint8List>> getFileResponseForUrl(String url) =>
      _downloadWithFallback<Uint8List>(
        'getFileResponseForUrl',
        url,
        ResponseType.bytes,
      );

  Future<Response<String>> getTextResponseForUrl(String url) =>
      _downloadWithFallback<String>(
        'getTextResponseForUrl',
        url,
        ResponseType.plain,
      );

  /// Null when this build is current; throws when no official host
  /// answers. v0.2.18: the version source is the official site
  /// latest-openhubs.json (api2 first); GitHub release paths retired.
  Future<Map<String, dynamic>?> checkForUpdate(UpdateChannel channel) async {
    final release = await newestRelease(channel);
    final remote = ReleaseVersion.tryParse(release['tag_name'] as String);
    final installed = installedReleaseVersion(globalState.packageInfo.version);
    return remote != null && remote > installed ? release : null;
  }

  Future<Map<String, dynamic>> newestRelease(UpdateChannel channel) async {
    Object? lastError;
    for (final url in v018.latestJsonUrls()) {
      try {
        final response = await dio.get<Map<String, dynamic>>(
          url,
          options: Options(responseType: ResponseType.json),
        );
        final data = response.data;
        if (data != null && data['tag_name'] is String) return data;
        lastError = FormatException(
          'latest-openhubs.json missing tag_name',
          url,
        );
      } catch (error) {
        lastError = error;
        commonPrint.log(
          'latest-openhubs.json retry host=${Uri.tryParse(url)?.host} '
          'stage=${downloadStageOf(error)}',
          logLevel: LogLevel.debug,
        );
      }
    }
    throw lastError ?? StateError('latest-openhubs.json unreachable');
  }

  Future<String> downloadVerifiedRelease({
    required String tag,
    required String name,
    required String directory,
    ProgressCallback? onReceiveProgress,
    CancelToken? cancelToken,
  }) async {
    final checksums = updateChecksumsName(tag);
    final sums = await _releaseFile(
      checksums,
      () => releaseDio.getUri<String>(
        releaseAssetUri(tag, checksums),
        options: Options(responseType: ResponseType.plain),
        cancelToken: cancelToken,
      ),
    );
    final expected = releaseChecksum(sums.data ?? '', name);
    if (expected == null) {
      throw ReleaseFileMissingException(name);
    }
    final path = join(directory, name);
    final uri = releaseAssetUri(tag, name);
    await _releaseFile(name, () async {
      if (app case final android?) {
        await android.downloadFile(
          uri,
          path,
          title: name,
          onReceiveProgress: onReceiveProgress ?? (_, _) {},
          cancelToken: cancelToken ?? CancelToken(),
        );
      } else {
        await releaseDio.downloadUri(
          uri,
          path,
          onReceiveProgress: onReceiveProgress,
          cancelToken: cancelToken,
        );
      }
    });
    if (await fileSha256(path) != expected) {
      throw ReleaseNotVerifiedException(name);
    }
    return path;
  }
}

// DownloadManager reports an HTTP failure by its status code.
Future<T> _releaseFile<T>(String name, Future<T> Function() fetch) async {
  try {
    return await fetch();
  } on DioException catch (error) {
    if (error.response?.statusCode == HttpStatus.notFound) {
      throw ReleaseFileMissingException(name);
    }
    rethrow;
  } on SystemDownloadException catch (error) {
    if (error.reason == HttpStatus.notFound) {
      throw ReleaseFileMissingException(name);
    }
    rethrow;
  }
}

final request = Request();

/// Some subscription servers send a gzip or zlib body without saying so in
/// Content-Encoding, which is the only signal dart:io decompresses on.
Uint8List decompressUnlabeled(Uint8List bytes) {
  final codec = switch (bytes) {
    [0x1f, 0x8b, ...] => gzip,
    [0x78, final flags, ...] when (0x78 << 8 | flags) % 31 == 0 => zlib,
    _ => null,
  };
  if (codec == null) {
    return bytes;
  }
  try {
    return Uint8List.fromList(codec.decode(bytes));
  } on FormatException {
    return bytes;
  }
}

/// dart:io turns [Uri.userInfo] into Basic credentials still percent-encoded.
@visibleForTesting
({Uri uri, Map<String, Object> headers}) downloadTarget(String url) {
  final uri = url.webUri ?? Uri.parse(url);
  if (uri.userInfo.isEmpty) {
    return (uri: uri, headers: const {});
  }
  final credentials = uri.userInfo.split(':').map(_decodeUserInfo).join(':');
  return (
    uri: uri.replace(userInfo: ''),
    headers: {
      HttpHeaders.authorizationHeader:
          'Basic ${base64.encode(utf8.encode(credentials))}',
    },
  );
}

String _decodeUserInfo(String value) {
  try {
    return Uri.decodeComponent(value);
  } on ArgumentError {
    return value;
  }
}

String? getFileNameForDisposition(String? disposition) {
  if (disposition == null) return null;
  final parseValue = HeaderValue.parse(disposition);
  final parameters = parseValue.parameters;
  final fileNamePointKey = parameters.keys.firstWhere(
    (key) => key == 'filename*',
    orElse: () => '',
  );
  if (fileNamePointKey.isNotEmpty) {
    final res = parameters[fileNamePointKey]?.split("''") ?? [];
    if (res.length >= 2) {
      return Uri.decodeComponent(res[1]);
    }
  }
  final fileNameKey = parameters.keys.firstWhere(
    (key) => key == 'filename',
    orElse: () => '',
  );
  if (fileNameKey.isEmpty) return null;
  return parameters[fileNameKey];
}

/// Official hosts a download may fall back across, api2 first.
const officialPanelHosts = v018.officialHosts;

@visibleForTesting
List<String> officialFallbackUrls(String url) => v018.officialFallbackUrls(url);

@visibleForTesting
bool isConnectionStageFailure(Object error) {
  if (error is DioException) {
    return switch (error.type) {
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => true,
      _ => false,
    };
  }
  return error is SocketException || error is TimeoutException;
}

/// Connection failures and HTTP 502/503/504 may retry another
/// official host; other HTTP answers are verdicts, never retried.
@visibleForTesting
bool isRetryableDownloadFailure(Object error) {
  if (isConnectionStageFailure(error)) return true;
  return error is DioException &&
      error.type == DioExceptionType.badResponse &&
      v018.isRetryableHttpStatus(error.response?.statusCode);
}

String downloadStageOf(Object error) {
  if (error is DioException) {
    return switch (error.type) {
      DioExceptionType.connectionError => 'connect',
      DioExceptionType.connectionTimeout => 'connect-timeout',
      DioExceptionType.sendTimeout => 'send-timeout',
      DioExceptionType.receiveTimeout => 'receive-timeout',
      DioExceptionType.badCertificate => 'tls',
      DioExceptionType.badResponse => 'http-${error.response?.statusCode ?? 0}',
      _ => error.type.name,
    };
  }
  if (error is SocketException) return 'connect';
  if (error is TimeoutException) return 'timeout';
  return 'other';
}
