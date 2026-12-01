import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/platform/platform_io.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/providers/app_providers.dart';
import 'widgets/revision_audio_player.dart';
import 'widgets/revision_web_view.dart';

class RevisionViewerScreen extends ConsumerStatefulWidget {
  final String classId;
  final String topicId;
  final String revisionPage;
  final String title;

  const RevisionViewerScreen({
    super.key,
    required this.classId,
    required this.topicId,
    required this.revisionPage,
    required this.title,
  });

  @override
  ConsumerState<RevisionViewerScreen> createState() => _RevisionViewerScreenState();
}

class _RevisionViewerScreenState extends ConsumerState<RevisionViewerScreen> {
  WebViewController? _controller;
  String? _webHtmlContent;
  bool _isLoading = true;
  String? _error;
  String? _bundleLocalDir;
  String _effectiveClassId = '';
  final List<String> _diagnostics = [];

  String _resolveEffectiveClassId() {
    if (widget.topicId.startsWith('c03_')) return 'class_3';
    if (widget.topicId.startsWith('c04_')) return 'class_4';
    if (widget.topicId.startsWith('c05_')) return 'class_5';
    if (widget.topicId.startsWith('c06_')) return 'class_6';
    if (widget.topicId.startsWith('c07_')) return 'class_7';
    return widget.classId;
  }

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  Future<void> _initWebView() async {
    try {
      final effectiveClassId = _resolveEffectiveClassId();
      final bundleManager = ref.read(bundleManagerServiceProvider);
      final bundle = await bundleManager.getInstalledBundle(effectiveClassId);

      _diagnostics.add('Class ID: $effectiveClassId (topic: ${widget.topicId})');

      if (bundle == null) {
        _diagnostics.add('Bundle status: NOT FOUND in installed_bundles');
        setState(() {
          _error = 'Offline revision bundle for ${effectiveClassId.toUpperCase()} is not installed yet.';
          _isLoading = false;
        });
        return;
      }
      _bundleLocalDir = bundle.localDir;
      _effectiveClassId = effectiveClassId;

      // Normalize and validate local path inside bundle directory
      final normalizedRel = widget.revisionPage.replaceAll('\\', '/');
      if (normalizedRel.isEmpty || normalizedRel.contains('..') || normalizedRel.startsWith('/')) {
        _diagnostics.add('Path validation failed: $normalizedRel');
        setState(() {
          _error = 'Invalid local revision path.';
          _isLoading = false;
        });
        return;
      }

      final filePath = p.join(bundle.localDir, normalizedRel);
      final fileExists = await localFileExists(filePath);
      _diagnostics.add('HTML path: $filePath (exists: $fileExists)');

      if (!fileExists) {
        setState(() {
          _error = 'Revision page not found locally ($normalizedRel).';
          _isLoading = false;
        });
        return;
      }

      // Read local HTML, CSS, and JS securely in Dart (no unrestricted file:// WebView access needed)
      String htmlContent = (await readLocalTextFile(filePath)) ?? '';

      final cssPath = p.join(bundle.localDir, 'shared', 'revision.css');
      final jsPath = p.join(bundle.localDir, 'shared', 'revision.js');
      final cssExists = await localFileExists(cssPath);
      final jsExists = await localFileExists(jsPath);
      _diagnostics.add('CSS exists: $cssExists | JS exists: $jsExists');

      if (cssExists) {
        final cssText = (await readLocalTextFile(cssPath)) ?? '';
        htmlContent = htmlContent.replaceFirst(
          '<link rel="stylesheet" href="../../shared/revision.css">',
          '<style>\n$cssText\n</style>',
        );
      }

      if (jsExists) {
        final jsText = (await readLocalTextFile(jsPath)) ?? '';
        htmlContent = htmlContent.replaceFirst(
          '<script src="../../shared/revision.js"></script>',
          '<script>\n$jsText\n</script>',
        );
      }

      final localeCode = ref.read(localeProvider).languageCode;
      final lang = (localeCode == 'kn' || localeCode == 'hi') ? localeCode : 'en';
      final isDark = ref.read(themeModeProvider) == ThemeMode.dark;

      if (kIsWeb) {
        final webBootstrap = '''
<script>
window.ShikshaBridge = {
  postMessage: function(msg) { window.parent.postMessage(msg, '*'); }
};
window.addEventListener('DOMContentLoaded', function() {
  if (typeof setLang === 'function') setLang('$lang');
  document.body.classList.toggle('dark', $isDark);
});
</script>
''';
        final webHtml = htmlContent.contains('</body>')
            ? htmlContent.replaceFirst('</body>', '$webBootstrap</body>')
            : '$htmlContent\n$webBootstrap';
        if (mounted) {
          setState(() {
            _webHtmlContent = webHtml;
            _isLoading = false;
          });
        }
        return;
      }

      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC))
        ..setNavigationDelegate(
          NavigationDelegate(
            onNavigationRequest: (NavigationRequest request) {
              // Strict offline isolation: allow only about:blank / data: from loadHtmlString,
              // block ALL remote http/https and external file:// navigation.
              final uri = Uri.tryParse(request.url);
              if (uri == null) return NavigationDecision.prevent;
              if (uri.scheme == 'about' || uri.scheme == 'data') {
                return NavigationDecision.navigate;
              }
              _diagnostics.add('Blocked navigation: ${request.url}');
              return NavigationDecision.prevent;
            },
            onWebResourceError: (WebResourceError error) {
              _diagnostics.add(
                'WebView Error [${error.errorCode}/${error.errorType?.name}]: ${error.description}',
              );
              if (mounted && error.isForMainFrame == true) {
                setState(() {
                  _error = 'WebView failed to render revision (${error.errorCode}: ${error.description}).';
                  _isLoading = false;
                });
              }
            },
            onPageFinished: (_) async {
              try {
                await _controller?.runJavaScript(
                  "if (typeof setLang === 'function') setLang('$lang'); "
                  "document.body.classList.toggle('dark', $isDark);",
                );
              } catch (_) {}
              if (mounted) setState(() => _isLoading = false);
            },
          ),
        )
        ..addJavaScriptChannel(
          'ShikshaBridge',
          onMessageReceived: (JavaScriptMessage msg) {
            _handleBridgeMessage(msg.message);
          },
        );

      await controller.loadHtmlString(htmlContent);

      if (mounted) {
        setState(() {
          _controller = controller;
        });
      }
    } catch (e) {
      _diagnostics.add('Exception: $e');
      if (mounted) {
        setState(() {
          _error = 'Unable to open offline revision page: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _handleBridgeMessage(String raw) {
    try {
      final data = json.decode(raw) as Map<String, dynamic>;
      final action = data['action'] as String?;
      if (action == 'open_quiz') {
        final targetTopic = (data['topicId'] as String?) ?? widget.topicId;
        if (mounted) {
          context.push('/quiz/$targetTopic');
        }
      }
    } catch (_) {
      // Ignore malformed bridge messages
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Practice Quiz',
            icon: const Icon(Icons.quiz_rounded, color: AppColors.primaryIndigo),
            onPressed: () => context.push('/quiz/${widget.topicId}'),
          ),
        ],
      ),
      body: _error != null
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.offline_pin_outlined, size: 52, color: AppColors.secondaryText),
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
                    if (kDebugMode && _diagnostics.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _diagnostics.join('\n'),
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.push('/quiz/${widget.topicId}'),
                      child: const Text('Go to Adaptive Quiz'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                if (_bundleLocalDir != null)
                  RevisionAudioPlayer(
                    classId: _effectiveClassId,
                    topicId: widget.topicId,
                    initialLanguage: ref.watch(activeStudentProvider).value?.preferredLanguage ?? 'en',
                  ),
                Expanded(
                  child: Stack(
                    children: [
                      if (kIsWeb && _webHtmlContent != null)
                        RevisionWebHtmlView(
                          htmlContent: _webHtmlContent!,
                          onBridgeMessage: _handleBridgeMessage,
                        )
                      else if (_controller != null)
                        WebViewWidget(controller: _controller!),
                      if (_isLoading) const Center(child: CircularProgressIndicator()),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
