import 'package:flutter/widgets.dart';

/// Stub for non-web platforms where `webview_flutter` is used directly.
class RevisionWebHtmlView extends StatelessWidget {
  final String htmlContent;
  final void Function(String message)? onBridgeMessage;

  const RevisionWebHtmlView({
    super.key,
    required this.htmlContent,
    this.onBridgeMessage,
  });

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
