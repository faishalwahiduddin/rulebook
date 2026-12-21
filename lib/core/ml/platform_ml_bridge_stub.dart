/// Web/unsupported stub.
class PlatformMlBridge {
  PlatformMlBridge._();
  static final PlatformMlBridge instance = PlatformMlBridge._();

  bool get isSupported => false;

  Future<String?> scanAndRecognizeText() async => null;
}
