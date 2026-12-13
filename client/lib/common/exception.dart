/// An error carrying a machine-readable panel [reason] (login and
/// billing failures), so the UI can name the exact cause instead of a
/// generic HTTP status line.
abstract interface class ReasonedException implements Exception {
  String? get reason;
  String get message;
}

final class MessageException implements Exception {
  final String message;

  const MessageException(this.message);

  @override
  String toString() => message;
}

final class AgeSecretKeyRequiredException implements Exception {
  const AgeSecretKeyRequiredException();
}

/// [reason] is DownloadManager's COLUMN_REASON, null without a download.
final class SystemDownloadException implements Exception {
  final int? reason;

  const SystemDownloadException(this.reason);

  @override
  String toString() => 'SystemDownloadException: $reason';
}

/// The release lacks [name], or its checksum file does not list it.
final class ReleaseFileMissingException implements Exception {
  final String name;

  const ReleaseFileMissingException(this.name);

  @override
  String toString() => 'ReleaseFileMissingException: $name';
}

final class ReleaseNotVerifiedException implements Exception {
  final String name;

  const ReleaseNotVerifiedException(this.name);

  @override
  String toString() => 'ReleaseNotVerifiedException: $name';
}
