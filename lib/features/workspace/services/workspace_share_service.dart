import 'package:flutter/services.dart';

import '../domain/workspace_models.dart';

class WorkspaceShareService {
  static const _channel = MethodChannel('app.digimala.mobile/share');

  static Future<void> share(SpiritualWorkspace workspace) async {
    await shareText(
      'Join ${workspace.name} on DigiMala\nCode: ${workspace.formattedCode}',
    );
  }

  static Future<void> shareText(String text) async {
    await _channel.invokeMethod<void>('text', text);
  }
}
