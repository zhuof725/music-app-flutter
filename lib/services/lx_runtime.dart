import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:webview_flutter/webview_flutter.dart';

/// 洛雪音源运行时。
///
/// 音源是给 LX Music 写的 JS 脚本,用 `lx.on('request')` 注册处理器,
/// 通过 `lx.request(url, options, cb)` 发 HTTP。这里用隐藏 WebView 跑脚本,
/// 把 HTTP 请求转交给 Dart(绕开浏览器的跨域限制),再按 LX 的事件协议回传。
class LxRuntime {
  LxRuntime._();

  static final LxRuntime instance = LxRuntime._();

  WebViewController? _controller;
  final Completer<void> _pageReady = Completer<void>();
  Completer<bool>? _inited;

  final Map<int, Completer<_LxResponse>> _httpPending = {};
  final Map<int, Completer<String>> _callPending = {};
  int _httpSeq = 0;
  int _callSeq = 0;

  bool _sourceReady = false;
  String? _lastError;
  Map<String, dynamic> _sources = const {};

  bool get isReady => _sourceReady;

  String? get lastError => _lastError;

  Map<String, dynamic> get sources => _sources;

  /// 把 WebView 挂到界面树里(必须挂在树里 JS 才会执行)
  WebViewController attach() {
    final existing = _controller;
    if (existing != null) return existing;

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..addJavaScriptChannel('LxBridge', onMessageReceived: _onMessage)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (!_pageReady.isCompleted) _pageReady.complete();
          },
        ),
      );

    _controller = controller;
    unawaited(controller.loadHtmlString(_shimHtml));
    return controller;
  }

  /// 载入一份音源脚本,等它 send(inited)
  Future<void> loadSource(String code) async {
    final controller = attach();
    await _pageReady.future.timeout(const Duration(seconds: 15));

    _sourceReady = false;
    _lastError = null;
    _sources = const {};
    _inited = Completer<bool>();

    // 每次换源都重载页面,避免脚本里的 const 重复声明
    await controller.loadHtmlString(_shimHtml);
    await Future<void>.delayed(const Duration(milliseconds: 250));

    try {
      await controller.runJavaScript(
        'try {\n$code\n} catch (e) { LxBridge.postMessage(JSON.stringify({kind:"error",message:String(e&&e.message||e)})); }',
      );
    } catch (e) {
      _lastError = '脚本执行失败:$e';
      throw StateError(_lastError!);
    }

    final ok = await _inited!.future.timeout(
      const Duration(seconds: 12),
      onTimeout: () => false,
    );
    if (!ok) {
      throw StateError(_lastError ?? '音源没有返回初始化结果');
    }
  }

  /// 请求播放地址
  Future<String> musicUrl({
    required String platform,
    required Map<String, dynamic> musicInfo,
    required String quality,
  }) async {
    if (!_sourceReady) {
      throw StateError('还没有可用的音源');
    }

    final id = ++_callSeq;
    final completer = Completer<String>();
    _callPending[id] = completer;

    final payload = jsonEncode({
      'source': platform,
      'action': 'musicUrl',
      'info': {'type': quality, 'musicInfo': musicInfo},
    });

    await _controller!.runJavaScript(
      'window.__lxCallSource($id, ${jsonEncode(payload)});',
    );

    return completer.future.timeout(
      const Duration(seconds: 25),
      onTimeout: () {
        _callPending.remove(id);
        throw TimeoutException('音源响应超时');
      },
    );
  }

  void _onMessage(JavaScriptMessage message) {
    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(message.message);
      if (decoded is! Map) return;
      data = Map<String, dynamic>.from(decoded);
    } catch (_) {
      return;
    }

    switch (data['kind']) {
      case 'send':
        _handleSend(data);
        break;
      case 'http':
        unawaited(_handleHttp(data));
        break;
      case 'result':
        _handleResult(data);
        break;
      case 'error':
        _lastError = data['message']?.toString();
        debugPrint('[lx] 脚本错误: $_lastError');
        break;
      case 'log':
        debugPrint('[lx] ${data['args']}');
        break;
    }
  }

  void _handleSend(Map<String, dynamic> data) {
    if (data['name'] != 'inited') return;
    final payload = data['data'];
    final ok = payload is Map && payload['status'] == true;
    if (payload is Map && payload['sources'] is Map) {
      _sources = Map<String, dynamic>.from(payload['sources'] as Map);
    }
    _sourceReady = ok;
    final completer = _inited;
    if (completer != null && !completer.isCompleted) completer.complete(ok);
  }

  void _handleResult(Map<String, dynamic> data) {
    final id = data['id'];
    if (id is! int) return;
    final completer = _callPending.remove(id);
    if (completer == null || completer.isCompleted) return;

    if (data['ok'] == true) {
      completer.complete(data['value']?.toString() ?? '');
    } else {
      completer.completeError(StateError(data['error']?.toString() ?? '音源返回失败'));
    }
  }

  Future<void> _handleHttp(Map<String, dynamic> data) async {
    final id = data['id'];
    if (id is! int) return;
    final url = data['url']?.toString() ?? '';
    final options = data['options'];
    final map = options is Map ? options : const {};

    final method = (map['method'] ?? 'GET').toString().toUpperCase();
    final headers = <String, String>{};
    final rawHeaders = map['headers'];
    if (rawHeaders is Map) {
      rawHeaders.forEach((k, v) => headers['$k'] = '$v');
    }

    try {
      final uri = Uri.parse(url);
      final timeout = (map['timeout'] is num)
          ? Duration(milliseconds: (map['timeout'] as num).toInt())
          : const Duration(seconds: 15);
      final body = map['body'];

      final http.Response response;
      if (method == 'POST') {
        response = await http
            .post(
              uri,
              headers: headers,
              body: body is String ? body : (body == null ? null : jsonEncode(body)),
            )
            .timeout(timeout);
      } else {
        response = await http.get(uri, headers: headers).timeout(timeout);
      }

      await _resolveHttp(id, null, {
        'statusCode': response.statusCode,
        'status': response.statusCode,
        'body': response.body,
        'headers': response.headers,
      });
    } catch (e) {
      await _resolveHttp(id, {'name': 'Error', 'message': '$e'}, null);
    }
  }

  Future<void> _resolveHttp(
    int id,
    Map<String, dynamic>? error,
    Map<String, dynamic>? response,
  ) async {
    _httpPending.remove(id);
    try {
      await _controller?.runJavaScript(
        'window.__lxHttpResolve($id, ${jsonEncode(error)}, ${jsonEncode(response)});',
      );
    } catch (_) {
      // 页面已销毁
    }
  }
}

class _LxResponse {
  const _LxResponse(this.statusCode, this.body);

  final int statusCode;
  final String body;
}
const String _shimHtml = r'''<!DOCTYPE html>
<html>
<head><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<style>html,body{margin:0;padding:0;background:transparent}</style></head>
<body>
<script>
window.__lxState = { handlers: {}, http: {}, httpId: 0 };
window.lx = {
  EVENT_NAMES: {
    request: 'request',
    inited: 'inited',
    updateAlert: 'updateAlert',
    downloadInfo: 'downloadInfo'
  },
  version: '2.9.0',
  env: 'desktop',
  on: function (name, handler) { window.__lxState.handlers[name] = handler; },
  send: function (name, data) {
    LxBridge.postMessage(JSON.stringify({ kind: 'send', name: name, data: data }));
  },
  request: function (url, options, callback) {
    var id = ++window.__lxState.httpId;
    window.__lxState.http[id] = callback;
    LxBridge.postMessage(JSON.stringify({
      kind: 'http', id: id, url: String(url), options: options || {}
    }));
  },
  utils: {
    buffer: {
      from: function (v) { return v; },
      to: function (v) { return v; }
    },
    crypto: {}
  }
};
window.__lxHttpResolve = function (id, error, response) {
  var cb = window.__lxState.http[id];
  delete window.__lxState.http[id];
  if (typeof cb === 'function') cb(error, response);
};
window.__lxCallSource = function (callId, payloadJson) {
  var handler = window.__lxState.handlers['request'];
  Promise.resolve()
    .then(function () {
      if (!handler) throw new Error('音源未注册 request 处理器');
      return handler(JSON.parse(payloadJson));
    })
    .then(function (value) {
      LxBridge.postMessage(JSON.stringify({ kind: 'result', id: callId, ok: true, value: value }));
    })
    .catch(function (err) {
      LxBridge.postMessage(JSON.stringify({
        kind: 'result', id: callId, ok: false, error: String((err && err.message) || err)
      }));
    });
};
(function () {
  var forward = function (level) {
    return function () {
      var args = Array.prototype.map.call(arguments, function (a) {
        try { return typeof a === 'string' ? a : JSON.stringify(a); } catch (e) { return String(a); }
      });
      LxBridge.postMessage(JSON.stringify({ kind: 'log', level: level, args: args.join(' ') }));
    };
  };
  console.log = forward('log');
  console.info = forward('log');
  console.warn = forward('log');
  console.error = forward('error');
  window.onerror = function (msg) {
    LxBridge.postMessage(JSON.stringify({ kind: 'error', message: String(msg) }));
  };
})();
</script>
</body>
</html>''';
