import 'dart:typed_data';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class StorageException implements Exception {
  StorageException(this.message);
  final String message;

  @override
  String toString() => message;
}

class StorageService {
  StorageService({
    ImagePicker? picker,
    http.Client? httpClient,
  })  : _picker = picker ?? ImagePicker(),
        _httpClient = httpClient ?? http.Client();

  static const String _bucketName = 'productos';
  static const Set<String> _allowedExtensions = {'png', 'jpg', 'jpeg'};

  final ImagePicker _picker;
  final http.Client _httpClient;

  String get _supabaseUrl {
    final String rawUrl = (dotenv.env['SUPABASE_URL'] ?? '').trim();
    if (rawUrl.isEmpty) return '';

    final Uri? parsed = Uri.tryParse(rawUrl);
    if (parsed != null && parsed.hasScheme && parsed.host.isNotEmpty) {
      return parsed.origin;
    }

    return rawUrl
        .replaceAll(RegExp(r'/rest/v1/?$'), '')
        .replaceAll(RegExp(r'/+$'), '');
  }

  String get _supabaseAnonKey =>
      (dotenv.env['SUPABASE_ANON_KEY'] ?? '').trim();

  /// Abre la galería, valida la extensión (.png, .jpg, .jpeg), sube los bytes
  /// al bucket público `productos` de Supabase Storage y retorna la URL pública.
  /// Retorna `null` si el usuario cancela la selección.
  Future<String?> pickAndUploadProductImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (pickedFile == null) return null;

    final String ext = _extractAndValidateExtension(pickedFile);
    final Uint8List bytes = await pickedFile.readAsBytes();
    final String fileName = 'prod_${DateTime.now().millisecondsSinceEpoch}.$ext';

    return _uploadBytes(
      bytes: bytes,
      fileName: fileName,
      extension: ext,
    );
  }

  String _extractAndValidateExtension(XFile file) {
    final String candidate = file.name.isNotEmpty ? file.name : file.path;
    final int dotIndex = candidate.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == candidate.length - 1) {
      throw StorageException(
        'El archivo seleccionado no tiene una extensión válida (.png, .jpg, .jpeg).',
      );
    }

    final String ext = candidate.substring(dotIndex + 1).toLowerCase();
    if (!_allowedExtensions.contains(ext)) {
      throw StorageException(
        'Formato ".$ext" no soportado. Selecciona una imagen .png, .jpg o .jpeg.',
      );
    }
    return ext;
  }

  Future<String> _uploadBytes({
    required Uint8List bytes,
    required String fileName,
    required String extension,
  }) async {
    final String supabaseUrl = _supabaseUrl;
    final String supabaseAnonKey = _supabaseAnonKey;

    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
      throw StorageException(
        'Faltan SUPABASE_URL o SUPABASE_ANON_KEY en assets/.env/.env.',
      );
    }

    final Uri uploadUri = Uri.parse(
      '$supabaseUrl/storage/v1/object/$_bucketName/$fileName',
    );

    final http.Response response = await _httpClient.post(
      uploadUri,
      headers: {
        'Authorization': 'Bearer $supabaseAnonKey',
        'apikey': supabaseAnonKey,
        'Content-Type': 'image/$extension',
      },
      body: bytes,
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StorageException(
        'Error al subir imagen a Supabase (${response.statusCode}): ${response.body}',
      );
    }

    return '$supabaseUrl/storage/v1/object/public/$_bucketName/$fileName';
  }
}
