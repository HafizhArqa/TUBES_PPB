import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class TeraApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;

  const TeraApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  @override
  String toString() => message;
}

class TeraApiResponse {
  final bool success;
  final String message;
  final dynamic data;
  final int statusCode;

  const TeraApiResponse({
    required this.success,
    required this.message,
    required this.data,
    required this.statusCode,
  });
}

class TeraApiClient {
  TeraApiClient({
    http.Client? client,
    String? baseUrl,
    String? authToken,
    String? activePelangganId,
    this.timeout = const Duration(seconds: 20),
  })  : _client = client ?? http.Client(),
        _baseUrl = _normalizeBaseUrl(
          baseUrl ??
              const String.fromEnvironment(
                'TERA_API_BASE_URL',
                defaultValue: 'http://10.0.2.2:8000/api/v1/pelanggan',
              ),
        ),
        _authToken = authToken ??
            const String.fromEnvironment('TERA_API_TOKEN', defaultValue: ''),
        _activePelangganId = activePelangganId?.trim().isEmpty == true
            ? null
            : activePelangganId?.trim();

  final http.Client _client;
  final Duration timeout;

  String _baseUrl;
  String _authToken;
  String? _activePelangganId;

  String get baseUrl => _baseUrl;
  String get authToken => _authToken;
  String? get activePelangganId => _activePelangganId;

  void configure({
    String? baseUrl,
    String? authToken,
    String? activePelangganId,
  }) {
    if (baseUrl != null && baseUrl.trim().isNotEmpty) {
      _baseUrl = _normalizeBaseUrl(baseUrl);
    }
    if (authToken != null) {
      _authToken = authToken.trim();
    }
    if (activePelangganId != null) {
      _activePelangganId =
          activePelangganId.trim().isEmpty ? null : activePelangganId.trim();
    }
  }

  static String _normalizeBaseUrl(String url) {
    final trimmed = url.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$cleanPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    final filtered = <String, String>{};
    queryParameters.forEach((key, value) {
      if (value.trim().isNotEmpty) {
        filtered[key] = value.trim();
      }
    });
    return filtered.isEmpty ? uri : uri.replace(queryParameters: filtered);
  }

  Map<String, String> _headers({
    String? pelangganIdOverride,
    bool jsonContentType = false,
  }) {
    final headers = <String, String>{
      HttpHeaders.acceptHeader: 'application/json',
    };
    if (jsonContentType) {
      headers[HttpHeaders.contentTypeHeader] = 'application/json; charset=UTF-8';
    }
    if (_authToken.isNotEmpty) {
      headers[HttpHeaders.authorizationHeader] = 'Bearer $_authToken';
    }
    final effectivePelanggan = (pelangganIdOverride ?? _activePelangganId)?.trim();
    if (effectivePelanggan != null &&
        effectivePelanggan.isNotEmpty &&
        int.tryParse(effectivePelanggan) != null) {
      headers['X-Pelanggan-Id'] = effectivePelanggan;
    }
    return headers;
  }

  Future<TeraApiResponse> get(
    String path, {
    Map<String, String>? queryParameters,
    String? pelangganId,
  }) async {
    try {
      final response = await _client
          .get(
            _buildUri(path, queryParameters),
            headers: _headers(pelangganIdOverride: pelangganId),
          )
          .timeout(timeout);
      return _handleResponse(response);
    } on TeraApiException {
      rethrow;
    } on TimeoutException {
      throw const TeraApiException('Koneksi timeout. Coba lagi.');
    } on SocketException {
      throw const TeraApiException('Tidak dapat terhubung ke server.');
    } on http.ClientException {
      throw const TeraApiException('Permintaan jaringan gagal.');
    } catch (_) {
      throw const TeraApiException('Terjadi kendala saat memuat data.');
    }
  }

  Future<TeraApiResponse> postJson(
    String path, {
    Map<String, dynamic> body = const {},
    String? pelangganId,
  }) async {
    try {
      final response = await _client
          .post(
            _buildUri(path),
            headers: _headers(
              pelangganIdOverride: pelangganId,
              jsonContentType: true,
            ),
            body: jsonEncode(body),
          )
          .timeout(timeout);
      return _handleResponse(response);
    } on TeraApiException {
      rethrow;
    } on TimeoutException {
      throw const TeraApiException('Koneksi timeout. Coba lagi.');
    } on SocketException {
      throw const TeraApiException('Tidak dapat terhubung ke server.');
    } on http.ClientException {
      throw const TeraApiException('Permintaan jaringan gagal.');
    } catch (_) {
      throw const TeraApiException('Terjadi kendala saat mengirim data.');
    }
  }

  Future<TeraApiResponse> postMultipart(
    String path, {
    required Map<String, String> fields,
    String? fileField,
    String? filePath,
    Uint8List? fileBytes,
    String? fileName,
    String? pelangganId,
  }) async {
    try {
      final request = http.MultipartRequest('POST', _buildUri(path))
        ..headers.addAll(_headers(pelangganIdOverride: pelangganId))
        ..fields.addAll(fields);

      if (fileField != null && fileField.isNotEmpty) {
        if (fileBytes != null && fileBytes.isNotEmpty) {
          request.files.add(
            http.MultipartFile.fromBytes(
              fileField,
              fileBytes,
              filename: fileName ?? 'attachment',
            ),
          );
        } else if (filePath != null && filePath.trim().isNotEmpty) {
          request.files.add(
            await http.MultipartFile.fromPath(
              fileField,
              filePath,
              filename: fileName,
            ),
          );
        }
      }

      final streamed = await _client.send(request).timeout(timeout);
      final response = await http.Response.fromStream(streamed);
      return _handleResponse(response);
    } on TeraApiException {
      rethrow;
    } on TimeoutException {
      throw const TeraApiException('Unggah berkas timeout. Coba lagi.');
    } on SocketException {
      throw const TeraApiException('Tidak dapat terhubung ke server.');
    } on http.ClientException {
      throw const TeraApiException('Pengiriman berkas gagal.');
    } catch (_) {
      throw const TeraApiException('Gagal mengirim formulir ke server.');
    }
  }

  TeraApiResponse _handleResponse(http.Response response) {
    Map<String, dynamic>? decoded;
    if (response.body.isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {
        decoded = null;
      }
    }

    final isHttpOk = response.statusCode >= 200 && response.statusCode < 300;
    final success = decoded != null ? (decoded['success'] == true) : isHttpOk;
    final message = (decoded?['message'] as String?)?.trim();

    if (isHttpOk && success) {
      return TeraApiResponse(
        success: true,
        message: (message != null && message.isNotEmpty) ? message : 'OK',
        data: decoded?['data'],
        statusCode: response.statusCode,
      );
    }

    final fieldErrors = <String, List<String>>{};
    final rawErrors = decoded?['errors'];
    if (rawErrors is Map<String, dynamic>) {
      rawErrors.forEach((key, value) {
        if (value is List) {
          fieldErrors[key] = value.map((e) => e.toString()).toList();
        } else if (value != null) {
          fieldErrors[key] = [value.toString()];
        }
      });
    }

    final fallbackMessage = switch (response.statusCode) {
      401 => 'Sesi login berakhir. Silakan login ulang.',
      403 => 'Akses ditolak.',
      404 => 'Data tidak ditemukan.',
      422 => 'Data input tidak valid.',
      _ => 'Terjadi kesalahan server (${response.statusCode}).',
    };

    throw TeraApiException(
      (message != null && message.isNotEmpty) ? message : fallbackMessage,
      statusCode: response.statusCode,
      fieldErrors: fieldErrors,
    );
  }
}
