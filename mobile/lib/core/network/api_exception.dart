class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.code,
    this.platform,
    this.actionHint,
    this.category,
    this.authenticated,
  });

  final String message;
  final String? code;
  final String? platform;
  final String? actionHint;
  final String? category;
  final bool? authenticated;

  bool get supportsSessionRecovery =>
      actionHint == 'import_session' || actionHint == 'reconnect_session';

  @override
  String toString() => message;
}
