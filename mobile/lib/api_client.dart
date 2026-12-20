import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  const ApiException(this.message, [this.statusCode]);

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  static const _tokenKey = 'parcelproof_token';
  static const _baseUrlKey = 'parcelproof_api_url';
  static const _secureStorage = FlutterSecureStorage();
  final http.Client _http;
  final FlutterSecureStorage _storage = _secureStorage;

  String baseUrl = 'http://10.0.2.2:5000/api';
  String? token;

  Future<void> initialize() async {
    final preferences = await SharedPreferences.getInstance();
    baseUrl = preferences.getString(_baseUrlKey) ?? _defaultBaseUrl();
    token = await _storage.read(key: _tokenKey);
  }

  String _defaultBaseUrl() {
    if (kIsWeb) return 'http://localhost:5000/api';
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return 'http://127.0.0.1:5000/api';
      case TargetPlatform.android:
      case TargetPlatform.fuchsia:
        return 'http://10.0.2.2:5000/api';
    }
  }

  Future<void> saveToken(String? value) async {
    token = value;
    if (value == null || value.isEmpty) {
      await _storage.delete(key: _tokenKey);
    } else {
      await _storage.write(key: _tokenKey, value: value);
    }
  }

  Future<void> saveBaseUrl(String value) async {
    final parsed = Uri.tryParse(value.trim());
    if (parsed == null ||
        !parsed.hasAuthority ||
        (parsed.scheme != 'http' && parsed.scheme != 'https')) {
      throw const ApiException('Enter a valid HTTP or HTTPS API URL.');
    }
    baseUrl = value.trim().replaceFirst(RegExp(r'/+$'), '');
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_baseUrlKey, baseUrl);
  }

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final cleanQuery = <String, String>{};
    query?.forEach((key, value) {
      if (value != null && value.toString().isNotEmpty) {
        cleanQuery[key] = value.toString();
      }
    });
    final uri = Uri.parse('$baseUrl$path');
    return cleanQuery.isEmpty ? uri : uri.replace(queryParameters: cleanQuery);
  }

  Map<String, String> _headers({bool json = true}) => {
    if (json) 'Content-Type': 'application/json',
    if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request();
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ApiException('Could not connect to $baseUrl: $error');
    }
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final response = await _send(
      () => _http.get(_uri(path, query), headers: _headers(json: false)),
    );
    return _jsonResponse(response);
  }

  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final response = await _send(
      () => _http.post(
        _uri(path),
        headers: _headers(),
        body: jsonEncode(body ?? const <String, dynamic>{}),
      ),
    );
    return _jsonResponse(response);
  }

  Future<Map<String, dynamic>> put(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await _send(
      () => _http.put(_uri(path), headers: _headers(), body: jsonEncode(body)),
    );
    return _jsonResponse(response);
  }

  Future<Map<String, dynamic>> patch(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await _send(
      () =>
          _http.patch(_uri(path), headers: _headers(), body: jsonEncode(body)),
    );
    return _jsonResponse(response);
  }

  Future<Map<String, dynamic>> delete(String path) async {
    final response = await _send(
      () => _http.delete(_uri(path), headers: _headers(json: false)),
    );
    return _jsonResponse(response);
  }

  Future<Map<String, dynamic>> uploadEvidence({
    required PlatformFile file,
    required String parcelId,
    required String evidenceType,
  }) async {
    final request = http.MultipartRequest('POST', _uri('/evidence'))
      ..headers.addAll(_headers(json: false))
      ..fields['parcelId'] = parcelId
      ..fields['evidenceType'] = evidenceType
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          await file.readAsBytes(),
          filename: file.name,
        ),
      );
    final response = await _send(() async {
      final streamed = await _http.send(request);
      return http.Response.fromStream(streamed);
    });
    return _jsonResponse(response);
  }

  Future<Uint8List> download(String path, {Map<String, dynamic>? query}) async {
    final response = await _send(
      () => _http.get(_uri(path, query), headers: _headers(json: false)),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _exception(response);
    }
    return response.bodyBytes;
  }

  Map<String, dynamic> _jsonResponse(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _exception(response);
    }
    if (response.body.isEmpty) return <String, dynamic>{};
    final value = jsonDecode(utf8.decode(response.bodyBytes));
    if (value is Map<String, dynamic>) return value;
    throw const ApiException('The server returned an unexpected response.');
  }

  ApiException _exception(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic> &&
          decoded['message'] is String &&
          (decoded['message'] as String).isNotEmpty) {
        return ApiException(decoded['message'] as String, response.statusCode);
      }
    } on FormatException {
      // Fall back to the HTTP status when the server does not return JSON.
    }
    return ApiException(
      'Request failed (${response.statusCode}). Check the API connection.',
      response.statusCode,
    );
  }
}
