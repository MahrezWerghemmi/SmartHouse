import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({required String Function() baseUrl, http.Client? client})
      : _baseUrl = baseUrl,
        _client = client ?? http.Client();
  final String Function() _baseUrl;
  final http.Client _client;

  Uri _uri(String path) {
    final base = _baseUrl();
    if (base.isEmpty) throw const ApiException('No server address set. Open Settings to add one.');
    return Uri.parse('$base$path');
  }

  Future<Map<String, dynamic>> get(String path, {Duration? timeout}) =>
      _send(() => _client.get(_uri(path)), timeout ?? AppConfig.connectTimeout);

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) => _send(
        () => _client.post(
          _uri(path),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        ),
        AppConfig.receiveTimeout,
      );

  Future<Map<String, dynamic>> _send(Future<http.Response> Function() request, Duration timeout) async {
    try {
      return _decode(await request().timeout(timeout));
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('No answer from ${_baseUrl()} after ${timeout.inSeconds} s. '
          'The Raspberry Pi is unreachable: check that it is powered on, on the same Wi-Fi, and that server.py is running.');
    } on http.ClientException catch (e) {
      // Keep the real reason visible: it tells permission, firewall and
      // "server not running" problems apart.
      // e.message alone has no error code: the OS error (errno) is only in
      // e.toString(), e.g. "... (OS Error: No route to host, errno = 65) ...".
      final detail = e.toString();
      final lower = detail.toLowerCase();
      var hint = 'Check the Wi-Fi and the server address.';
      if (lower.contains('errno = 1)') || lower.contains('errno = 1,') || lower.contains('not permitted')) {
        hint = 'iPhone blocked local network access: Settings > Privacy & Security > Local Network > enable this app.';
      } else if (lower.contains('errno = 61') || lower.contains('errno = 111') || lower.contains('refused')) {
        hint = 'The Raspberry Pi refused the connection: is server.py running on port 8000?';
      } else if (lower.contains('errno = 65') || lower.contains('no route to host')) {
        hint = 'No route to the Raspberry Pi: the phone must be on the same Wi-Fi as the Pi, and the app must be allowed '
            'in Settings > Privacy & Security > Local Network.';
      } else if (lower.contains('errno = 60') || lower.contains('errno = 110') || lower.contains('timed out')) {
        hint = 'The Raspberry Pi does not answer: check its IP with hostname -I and the firewall (sudo ufw status).';
      } else if (lower.contains('errno = 51') || lower.contains('errno = 101') || lower.contains('unreachable')) {
        hint = 'Network unreachable: the phone is not on the same network as the Raspberry Pi.';
      } else if (lower.contains('failed host lookup')) {
        hint = 'The address is not valid. Use an IP like 192.168.1.100:8000.';
      }
      throw ApiException('Cannot reach ${_baseUrl()}\n$hint\n[$detail]');
    } on FormatException {
      throw const ApiException('The server sent data the app could not read.');
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException('Server returned ${response.statusCode}', statusCode: response.statusCode);
    }
    if (response.body.isEmpty) return {};
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Invalid response format from server');
    }
    return decoded;
  }

  void dispose() => _client.close();
}
