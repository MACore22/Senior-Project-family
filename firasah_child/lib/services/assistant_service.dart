/// Remote providers are intentionally unavailable until child-safe terms,
/// guardian authorization, disclosure and explicit consent are implemented.
enum AssistantMode { offline, remote }

class AssistantConfig {
  const AssistantConfig({this.mode = AssistantMode.offline});
  final AssistantMode mode;
}

abstract interface class AssistantProvider {
  Future<String> reply(String text, {required bool arabic});
}

class RemoteAssistantProvider implements AssistantProvider {
  const RemoteAssistantProvider();

  @override
  Future<String> reply(String text, {required bool arabic}) async {
    throw StateError('Remote assistant is not available in this prototype');
  }
}

class AssistantService {
  const AssistantService({
    required this.local,
    this.config = const AssistantConfig(),
  });
  final AssistantProvider local;
  final AssistantConfig config;

  Future<String> reply(String text, {required bool arabic}) {
    if (config.mode != AssistantMode.offline) {
      return const RemoteAssistantProvider().reply(text, arabic: arabic);
    }
    return local.reply(text, arabic: arabic);
  }
}
