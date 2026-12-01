// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:async';
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'package:flutter/widgets.dart';

/// Renders offline revision HTML directly in an isolated iframe on Flutter Web.
class RevisionWebHtmlView extends StatefulWidget {
  final String htmlContent;
  final void Function(String message)? onBridgeMessage;

  const RevisionWebHtmlView({
    super.key,
    required this.htmlContent,
    this.onBridgeMessage,
  });

  @override
  State<RevisionWebHtmlView> createState() => _RevisionWebHtmlViewState();
}

class _RevisionWebHtmlViewState extends State<RevisionWebHtmlView> {
  static int _viewCounter = 0;
  late final String _viewType;
  StreamSubscription<html.MessageEvent>? _msgSub;

  @override
  void initState() {
    super.initState();
    _viewCounter++;
    _viewType = 'shiksha-revision-iframe-$_viewCounter';

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final iframe = html.IFrameElement()
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..setAttribute('sandbox', 'allow-scripts')
        ..srcdoc = widget.htmlContent;
      return iframe;
    });

    _msgSub = html.window.onMessage.listen((event) {
      final data = event.data;
      if (data is String && widget.onBridgeMessage != null) {
        widget.onBridgeMessage!(data);
      }
    });
  }

  @override
  void dispose() {
    _msgSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
