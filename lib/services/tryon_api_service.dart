import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Service pour interagir avec l'API TryOn.com.
// --- RESULT TYPE ---
/// Rich result containing either bytes or a fallback URL
class TryOnResult {
  final Uint8List? imageBytes;
  final String? imageUrl;
  const TryOnResult({this.imageBytes, this.imageUrl});
  bool get hasBytes => imageBytes != null && imageBytes!.isNotEmpty;
}

class TryOnApiService {
  // Vos constantes API
  // J'ai mis à jour l'URL pour correspondre à l'endpoint de la requête initiale (POST)
  static const String _apiBaseUrl = 'https://tryon-api.com/api/v1/tryon';
  static const String _apiKey = 'ta_fa91cc6188c048f58ac2f7e887534032';

  // --- MÉTHODE POUR INTERROGER LE STATUT (Polling) ---
  Future<TryOnResult?> _pollForTryOnResultDetailed(String statusUrl) async {
    // Support absolute or relative status URLs
    final Uri statusUri = () {
      final u = Uri.parse(statusUrl);
      if (u.hasScheme) return u;
      return Uri.parse('https://tryon-api.com$statusUrl');
    }();

    // Durée d'attente maximale étendue : 300 tentatives * 2 secondes = 10 minutes.
    const int maxAttempts = 300;
    const Duration pollingInterval = Duration(seconds: 2);

    for (int i = 0; i < maxAttempts; i++) {
      await Future.delayed(pollingInterval);
      if (i % 15 == 0) {
        // Log toutes les 30s
        print('⏳ Polling attempt ${i + 1}/$maxAttempts for $statusUri');
      }

      try {
        // Requête de statut (nécessite le header Authorization)
        final response = await http.get(
          statusUri,
          headers: {'Authorization': 'Bearer $_apiKey'},
        );

        if (response.statusCode == 200) {
          // Could be JSON with status/imageUrl/imageBase64 or final bytes (rare)
          Map<String, dynamic>? data;
          try {
            data = json.decode(response.body) as Map<String, dynamic>;
          } catch (_) {
            data = null;
          }

          String? _readString(Map<String, dynamic> m, List<String> keys) {
            for (final k in keys) {
              if (m.containsKey(k) && m[k] is String && (m[k] as String).isNotEmpty) {
                return m[k] as String;
              }
            }
            return null;
          }

          if (data != null && data.containsKey('status')) {
            final status = (data['status']?.toString() ?? '').toLowerCase();
            if (status == 'completed') {
              // Prefer base64 if provided
              final base64Str = _readString(data, ['imageBase64', 'image_base64']);
              if (base64Str != null) {
                try {
                  final sanitized = base64Str.contains(',') ? base64Str.split(',').last : base64Str;
                  final bytes = base64.decode(sanitized);
                  return TryOnResult(imageBytes: bytes, imageUrl: null);
                } catch (e) {
                  print('Image base64 decode failed: $e');
                }
              }

              final imageUrlStr = _readString(data, ['imageUrl', 'image_url', 'resultUrl', 'url']);
              if (imageUrlStr == null) {
                print("COMPLETED but image URL/base64 missing. Body: ${response.body}");
                continue;
              }
              // 1) Read image URL
              final imageUrl = imageUrlStr;
              Uri imageUri = Uri.parse(imageUrl);
              print('✅ Job completed. Image URL: $imageUri');

              // 2) Try download strategies
              final strategies = <Future<http.Response> Function()>[
                () => http.get(imageUri, headers: {'Authorization': 'Bearer $_apiKey', 'Accept': 'image/*'}),
                () => http.get(imageUri, headers: {'Accept': 'image/*'}),
                () {
                  if (!imageUri.queryParameters.containsKey('api_key')) {
                    final qp = Map<String, String>.from(imageUri.queryParameters);
                    qp['api_key'] = _apiKey;
                    imageUri = imageUri.replace(queryParameters: qp);
                  }
                  return http.get(imageUri, headers: {'Accept': 'image/*'});
                },
              ];

              http.Response? ok;
              for (final run in strategies) {
                try {
                  final res = await run();
                  print('🎯 Image fetch attempt -> ${res.statusCode} (${imageUri.host})');
                  if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
                    ok = res; break;
                  }
                } catch (e) {
                  print('Image fetch attempt error: $e');
                }
              }

              if (ok != null) return TryOnResult(imageBytes: ok.bodyBytes, imageUrl: imageUri.toString());

              print('❌ Could not download final image after multiple strategies.');
              return TryOnResult(imageBytes: null, imageUrl: imageUri.toString());
            } else if (status == 'failed') {
              final err = _readString(data, ['error']) ?? _readString(data, ['message']) ?? 'Unknown error';
              final code = _readString(data, ['errorCode', 'error_code']) ?? '';
              print('❌ TRYON JOB FAILED: $err${code.isNotEmpty ? ' (code: ' + code + ')' : ''}');
              return null;
            } else {
              // processing or other transitional states -> keep polling
              continue;
            }
          }
        } else if (response.statusCode == 302 || response.statusCode == 303) {
          // Some APIs redirect to the final image URL
          final location = response.headers['location'];
          if (location != null && location.isNotEmpty) {
            print('🔁 Redirect to final image: $location');
            return TryOnResult(imageBytes: null, imageUrl: location);
          }
          print('Redirect received without Location header; will retry.');
          continue;
        } else {
          // Transient status during processing; keep polling
          print('⏳ Polling status ${response.statusCode} – will retry');
          continue;
        }
      } on http.ClientException catch (e) {
        print('Polling Network Error: $e');
        return null;
      } catch (e) {
        print('Polling Unexpected Error: $e');
        return null;
      }
    }

    print('⚠️ Polling timed out after 10 minutes. Job might still be processing on server.');
    return null;
  }

  // --- MÉTHODE PRINCIPALE (Initial POST) ---
  Future<TryOnResult?> generateTryOnDetailed({
    required File personImage,
    required File productImage,
  }) async {
    try {
      // Requête initiale
      var request = http.MultipartRequest('POST', Uri.parse(_apiBaseUrl));
      request.headers.addAll({
        'Authorization': 'Bearer $_apiKey',
        'Accept': 'application/json',
      });
      request.files.add(await http.MultipartFile.fromPath('person_images', personImage.path));
      request.files.add(await http.MultipartFile.fromPath('garment_images', productImage.path));
      request.fields['fast_mode'] = 'true';

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 202) {
        // Tâche acceptée, démarrer l'interrogation du statut (polling)
        final Map<String, dynamic> data = json.decode(response.body);
        String? statusUrl = data['statusUrl'] as String?;
        statusUrl ??= data['status_url'] as String?; // alternate key
        print('🕒 TryOn job accepted. Polling status from: https://tryon-api.com$statusUrl');

        if (statusUrl == null || statusUrl.isEmpty) {
          print('❌ statusUrl missing from 202 response: ${response.body}');
          return null;
        }
        return await _pollForTryOnResultDetailed(statusUrl);
      } else if (response.statusCode == 200) {
        // Could be final bytes or a JSON payload with imageUrl
        final contentType = response.headers['content-type'] ?? '';
        if (contentType.contains('application/json')) {
          try {
            final Map<String, dynamic> data = json.decode(response.body);
            // Prefer imageBase64 if provided
            final String? base64Str = (data['imageBase64'] as String?) ?? (data['image_base64'] as String?);
            if (base64Str != null && base64Str.isNotEmpty) {
              try {
                final sanitized = base64Str.contains(',') ? base64Str.split(',').last : base64Str;
                final bytes = base64.decode(sanitized);
                return TryOnResult(imageBytes: bytes, imageUrl: null);
              } catch (e) {
                print('Image base64 decode failed (immediate 200): $e');
              }
            }
            final imageUrlStr = (data['imageUrl'] as String?)
                ?? (data['image_url'] as String?)
                ?? (data['resultUrl'] as String?)
                ?? (data['url'] as String?);
            if (imageUrlStr != null && imageUrlStr.isNotEmpty) {
              return TryOnResult(imageBytes: null, imageUrl: imageUrlStr);
            }
          } catch (_) {}
        }
        return TryOnResult(imageBytes: response.bodyBytes, imageUrl: null);
      } else {
        print('❌ TryOn API Initial Error (Status: ${response.statusCode}): ${response.body}');
        return null;
      }
    } on SocketException {
      print('❌ Network Error: Could not connect to the TryOn API.');
      return null;
    } catch (e) {
      print('❌ Unexpected error during TryOn API call: $e');
      return null;
    }
  }

  // Backward-compatible wrapper that only returns bytes
  Future<Uint8List?> generateTryOn({
    required File personImage,
    required File productImage,
  }) async {
    final r = await generateTryOnDetailed(personImage: personImage, productImage: productImage);
    return r?.imageBytes;
  }
}
