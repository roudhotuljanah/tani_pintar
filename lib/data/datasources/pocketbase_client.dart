import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Kesalahan saat memanggil API. [message] sudah berbahasa Indonesia.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isNetwork;

  const ApiException(this.message, {this.statusCode, this.isNetwork = false});

  /// Token tidak valid / kedaluwarsa.
  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Berkas yang diunggah lewat multipart/form-data.
class UploadFile {
  final String field;
  final String filename;
  final List<int> bytes;
  final String contentType;

  const UploadFile({
    required this.field,
    required this.filename,
    required this.bytes,
    required this.contentType,
  });
}

/// Klien REST untuk PocketBase. Hanya memakai dart:io (tanpa paket tambahan).
class PocketBaseClient {
  PocketBaseClient._();

  static final PocketBaseClient instance = PocketBaseClient._();

  static const String defaultBaseUrl = 'http://192.168.123.19:8090';

  String baseUrl = defaultBaseUrl;
  String? token;
  Duration timeout = const Duration(seconds: 12);

  String get _base =>
      baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;

  /// Membungkus nilai string untuk dipakai di parameter `filter`.
  static String q(String value) =>
      '"${value.replaceAll('\\', '\\\\').replaceAll('"', '\\"')}"';

  // ---------------------------------------------------------------- inti

  Future<dynamic> send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    Map<String, String>? fields,
    List<UploadFile>? files,
  }) async {
    final Uri uri;
    try {
      uri = Uri.parse('$_base$path').replace(queryParameters: query);
    } catch (_) {
      throw const ApiException('Alamat server tidak valid.');
    }

    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final req = await client.openUrl(method, uri).timeout(timeout);
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (token != null && token!.isNotEmpty) {
        req.headers.set(HttpHeaders.authorizationHeader, token!);
      }

      if (files != null && files.isNotEmpty) {
        final boundary =
            '----taniPintar${DateTime.now().microsecondsSinceEpoch}';
        final payload = _multipartBody(boundary, fields ?? const {}, files);
        req.headers.set(
          HttpHeaders.contentTypeHeader,
          'multipart/form-data; boundary=$boundary',
        );
        req.contentLength = payload.length;
        req.add(payload);
      } else if (body != null) {
        final payload = utf8.encode(jsonEncode(body));
        req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        req.contentLength = payload.length;
        req.add(payload);
      }

      final res = await req.close().timeout(timeout);
      final text = await res.transform(utf8.decoder).join().timeout(timeout);

      dynamic json;
      if (text.isNotEmpty) {
        try {
          json = jsonDecode(text);
        } catch (_) {
          json = null;
        }
      }

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return json;
      }
      throw ApiException(
        _errorMessage(res.statusCode, json),
        statusCode: res.statusCode,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'Server tidak merespons. Periksa koneksi dan alamat server.',
        isNetwork: true,
      );
    } on SocketException {
      throw const ApiException(
        'Tidak bisa terhubung ke server. Periksa koneksi dan alamat server.',
        isNetwork: true,
      );
    } on HandshakeException {
      throw const ApiException(
        'Koneksi aman ke server gagal. Periksa alamat server.',
        isNetwork: true,
      );
    } on HttpException {
      throw const ApiException(
        'Koneksi ke server terputus.',
        isNetwork: true,
      );
    } finally {
      client.close(force: true);
    }
  }

  List<int> _multipartBody(
    String boundary,
    Map<String, String> fields,
    List<UploadFile> files,
  ) {
    final out = BytesBuilder();
    void write(String s) => out.add(utf8.encode(s));

    fields.forEach((name, value) {
      write('--$boundary\r\n');
      write('Content-Disposition: form-data; name="$name"\r\n\r\n');
      write('$value\r\n');
    });
    for (final f in files) {
      write('--$boundary\r\n');
      write(
        'Content-Disposition: form-data; name="${f.field}"; filename="${f.filename}"\r\n',
      );
      write('Content-Type: ${f.contentType}\r\n\r\n');
      out.add(f.bytes);
      write('\r\n');
    }
    write('--$boundary--\r\n');
    return out.toBytes();
  }

  String _errorMessage(int status, dynamic json) {
    String? fromServer;
    if (json is Map) {
      final data = json['data'];
      if (data is Map && data.isNotEmpty) {
        final first = data.values.first;
        if (first is Map && first['message'] is String) {
          fromServer = first['message'] as String;
        }
      }
      fromServer ??= json['message'] is String ? json['message'] as String : null;
    }
    switch (status) {
      case 401:
        return 'Sesi berakhir. Silakan masuk lagi.';
      case 403:
        return 'Akses ditolak oleh server.';
      case 404:
        return 'Data tidak ditemukan di server.';
      case 413:
        return 'Ukuran berkas terlalu besar.';
      default:
        if (status >= 500) return 'Server sedang bermasalah (kode $status).';
        return fromServer ?? 'Permintaan ditolak (kode $status).';
    }
  }

  // ------------------------------------------------------------ pembantu

  Future<bool> health() async {
    try {
      await send('GET', '/api/health');
      return true;
    } on ApiException {
      return false;
    }
  }

  /// Login. Mengembalikan peta {token, record}. Token otomatis disimpan.
  Future<Map<String, dynamic>> authWithPassword(
    String collection,
    String identity,
    String password,
  ) async {
    final res = await send(
      'POST',
      '/api/collections/$collection/auth-with-password',
      body: {'identity': identity, 'password': password},
    );
    final map = Map<String, dynamic>.from(res as Map);
    token = map['token'] as String?;
    return map;
  }

  Future<Map<String, dynamic>> authRefresh(String collection) async {
    final res = await send('POST', '/api/collections/$collection/auth-refresh');
    final map = Map<String, dynamic>.from(res as Map);
    token = map['token'] as String?;
    return map;
  }

  /// Satu halaman data.
  Future<Map<String, dynamic>> listPage(
    String collection, {
    int page = 1,
    int perPage = 100,
    String? filter,
    String? sort,
  }) async {
    final res = await send(
      'GET',
      '/api/collections/$collection/records',
      query: {
        'page': '$page',
        'perPage': '$perPage',
        if (filter != null && filter.isNotEmpty) 'filter': filter,
        if (sort != null && sort.isNotEmpty) 'sort': sort,
      },
    );
    return Map<String, dynamic>.from(res as Map);
  }

  /// Semua data (menelusuri seluruh halaman).
  Future<List<Map<String, dynamic>>> listAll(
    String collection, {
    String? filter,
    String? sort,
  }) async {
    final all = <Map<String, dynamic>>[];
    var page = 1;
    while (true) {
      final res = await listPage(
        collection,
        page: page,
        perPage: 100,
        filter: filter,
        sort: sort,
      );
      final items = (res['items'] as List? ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      all.addAll(items);
      final totalPages = (res['totalPages'] as num?)?.toInt() ?? 1;
      if (page >= totalPages || items.isEmpty) break;
      page++;
    }
    return all;
  }

  Future<Map<String, dynamic>> create(
    String collection,
    Map<String, dynamic> data,
  ) async {
    final res = await send(
      'POST',
      '/api/collections/$collection/records',
      body: data,
    );
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> createWithFile(
    String collection,
    Map<String, String> fields,
    UploadFile file,
  ) async {
    final res = await send(
      'POST',
      '/api/collections/$collection/records',
      fields: fields,
      files: [file],
    );
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> update(
    String collection,
    String id,
    Map<String, dynamic> data,
  ) async {
    final res = await send(
      'PATCH',
      '/api/collections/$collection/records/$id',
      body: data,
    );
    return Map<String, dynamic>.from(res as Map);
  }

  Future<void> delete(String collection, String id) async {
    await send('DELETE', '/api/collections/$collection/records/$id');
  }

  /// Alamat berkas milik sebuah record (foto).
  String fileUrl(String collection, String recordId, String filename) =>
      '$_base/api/files/$collection/$recordId/$filename';

  static String contentTypeFor(String path) {
    final p = path.toLowerCase();
    if (p.endsWith('.png')) return 'image/png';
    if (p.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
