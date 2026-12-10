import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../theme/app_theme.dart';

/// A rich, production-grade WebView screen with navigation controls,
/// progress indicator, scheme interception (UPI, WhatsApp, mailto), and error recovery.
class AppWebViewScreen extends StatefulWidget {
  final String initialUrl;
  final String title;
  final bool showControls;
  final ValueChanged<String>? onPaymentCompleted;

  const AppWebViewScreen({
    super.key,
    required this.initialUrl,
    this.title = 'Web View',
    this.showControls = true,
    this.onPaymentCompleted,
  });

  /// Convenient helper to open any URL in this WebView screen
  static Future<void> open(
    BuildContext context, {
    required String url,
    String title = 'Web View',
    ValueChanged<String>? onPaymentCompleted,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AppWebViewScreen(
          initialUrl: url,
          title: title,
          onPaymentCompleted: onPaymentCompleted,
        ),
      ),
    );
  }

  @override
  State<AppWebViewScreen> createState() => _AppWebViewScreenState();
}

class _AppWebViewScreenState extends State<AppWebViewScreen> {
  late final WebViewController _controller;
  int _progress = 0;
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  String _currentUrl = '';
  bool _canGoBack = false;
  bool _canGoForward = false;

  @override
  void initState() {
    super.initState();
    _currentUrl = widget.initialUrl;
    _initWebViewController();
  }

  void _initWebViewController() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppTheme.background)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            if (mounted) {
              setState(() {
                _progress = progress;
                _isLoading = progress < 100;
              });
            }
          },
          onPageStarted: (String url) {
            if (mounted) {
              setState(() {
                _currentUrl = url;
                _isLoading = true;
                _hasError = false;
              });
              _updateNavButtons();
            }
          },
          onPageFinished: (String url) {
            if (mounted) {
              setState(() {
                _currentUrl = url;
                _isLoading = false;
              });
              _updateNavButtons();

              // Check for payment callback or success indicators in URL
              if (widget.onPaymentCompleted != null &&
                  (url.contains('status=success') ||
                      url.contains('payment=success') ||
                      url.contains('txn_status=SUCCESS'))) {
                widget.onPaymentCompleted!(url);
              }
            }
          },
          onWebResourceError: (WebResourceError error) {
            if (mounted && error.isForMainFrame == true) {
              setState(() {
                _hasError = true;
                _errorMessage = error.description;
                _isLoading = false;
              });
            }
          },
          onNavigationRequest: (NavigationRequest request) async {
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.navigate;

            // Intercept native mobile schemes (UPI, WhatsApp, Phone, Email)
            if (uri.scheme == 'upi' ||
                uri.scheme == 'whatsapp' ||
                uri.scheme == 'tel' ||
                uri.scheme == 'mailto' ||
                uri.scheme == 'intent') {
              try {
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                  return NavigationDecision.prevent;
                }
              } catch (e) {
                debugPrint('Could not launch external deep link: $e');
              }
            }
            return NavigationDecision.navigate;
          },
        ),
      );

    _loadCurrentUrl();
  }

  void _loadCurrentUrl() {
    final uri = Uri.tryParse(_currentUrl);
    if (uri != null) {
      _controller.loadRequest(uri);
    }
  }

  Future<void> _updateNavButtons() async {
    final back = await _controller.canGoBack();
    final forward = await _controller.canGoForward();
    if (mounted) {
      setState(() {
        _canGoBack = back;
        _canGoForward = forward;
      });
    }
  }

  Future<void> _handleBackPress() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
      _updateNavButtons();
    } else if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_canGoBack,
      onPopInvoked: (didPop) async {
        if (!didPop && _canGoBack) {
          await _controller.goBack();
          _updateNavButtons();
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          backgroundColor: AppTheme.surface,
          elevation: 2,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
            onPressed: _handleBackPress,
            tooltip: 'Back',
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(
                    Icons.lock_outline,
                    size: 11,
                    color: AppTheme.accentGreen,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      _cleanDomain(_currentUrl),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            if (widget.showControls) ...[
              IconButton(
                icon: Icon(
                  Icons.arrow_back,
                  size: 20,
                  color: _canGoBack ? AppTheme.textPrimary : Colors.white24,
                ),
                onPressed: _canGoBack
                    ? () async {
                        await _controller.goBack();
                        _updateNavButtons();
                      }
                    : null,
                tooltip: 'History Back',
              ),
              IconButton(
                icon: Icon(
                  Icons.arrow_forward,
                  size: 20,
                  color: _canGoForward ? AppTheme.textPrimary : Colors.white24,
                ),
                onPressed: _canGoForward
                    ? () async {
                        await _controller.goForward();
                        _updateNavButtons();
                      }
                    : null,
                tooltip: 'History Forward',
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 20),
                onPressed: () {
                  setState(() => _hasError = false);
                  _controller.reload();
                },
                tooltip: 'Reload',
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                color: AppTheme.cardBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppTheme.border),
                ),
                onSelected: (value) async {
                  if (value == 'open_browser') {
                    final uri = Uri.tryParse(_currentUrl);
                    if (uri != null) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  } else if (value == 'copy_link') {
                    await Clipboard.setData(ClipboardData(text: _currentUrl));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Link copied to clipboard!'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'open_browser',
                    child: Row(
                      children: [
                        Icon(Icons.open_in_browser, size: 18, color: AppTheme.primaryLight),
                        SizedBox(width: 12),
                        Text('Open in Browser', style: TextStyle(color: AppTheme.textPrimary)),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'copy_link',
                    child: Row(
                      children: [
                        Icon(Icons.copy, size: 18, color: AppTheme.primaryLight),
                        SizedBox(width: 12),
                        Text('Copy Link', style: TextStyle(color: AppTheme.textPrimary)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
          bottom: _isLoading
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(3.0),
                  child: LinearProgressIndicator(
                    value: _progress > 0 ? _progress / 100.0 : null,
                    backgroundColor: Colors.transparent,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                  ),
                )
              : null,
        ),
        body: _hasError ? _buildErrorView() : WebViewWidget(controller: _controller),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                size: 56,
                color: Colors.redAccent,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Unable to load web page',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage.isNotEmpty
                  ? _errorMessage
                  : 'Please check your internet connection or web address and try again.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Go Back'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.textSecondary,
                    side: const BorderSide(color: AppTheme.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _hasError = false;
                      _isLoading = true;
                    });
                    _loadCurrentUrl();
                  },
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Try Again'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _cleanDomain(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.host.isNotEmpty ? uri.host : url;
    } catch (_) {
      return url;
    }
  }
}
