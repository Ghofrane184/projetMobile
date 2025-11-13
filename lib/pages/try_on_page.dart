import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show consolidateHttpClientResponseBytes;
import 'package:flutter/services.dart' show rootBundle, Clipboard, ClipboardData;
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import '../services/tryon_api_service.dart';
import '../models/outfit.dart';
import '../models/tryon_history.dart';
import '../database/database_helper.dart';

class TryOnPage extends StatefulWidget {
  final Outfit outfit;
  const TryOnPage({super.key, required this.outfit});

  @override
  State<TryOnPage> createState() => _TryOnPageState();
}

class _TryOnPageState extends State<TryOnPage> {
  final db = DatabaseHelper.instance;
  File? userImage;
  Uint8List? generatedImage;
  String? generatedImageUrl; // when API returns only a URL
  bool loading = false;
  final TextEditingController _urlController = TextEditingController();

  final TryOnApiService tryOnService = TryOnApiService();

  Future<void> pickUserImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    final ext = picked.path.split('.').last.toLowerCase();
    if (!['jpg', 'jpeg', 'png'].contains(ext)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a JPG or PNG image.')),
      );
      return;
    }

    setState(() {
      userImage = File(picked.path);
      generatedImage = null;
    });
  }

  Future<File> _getGarmentFileFromAsset(String assetPath) async {
    final byteData = await rootBundle.load(assetPath);
    final tempDir = await getTemporaryDirectory();
    final ext = assetPath.split('.').last;
    final file = File('${tempDir.path}/garment_${widget.outfit.id}.$ext');
    await file.writeAsBytes(byteData.buffer.asUint8List());
    return file;
  }

  Future<File> _getGarmentFile(String path) async {
    // Local file path
    try {
      final f = File(path);
      if (f.existsSync()) return f;
    } catch (_) {}

    // Network URL
    if (path.startsWith('http')) {
      final tempDir = await getTemporaryDirectory();
      final ext = path.contains('.') ? path.split('.').last.split('?').first : 'jpg';
      final out = File('${tempDir.path}/garment_${widget.outfit.id}.$ext');
      final client = HttpClient();
      final uri = Uri.parse(path);
      final req = await client.getUrl(uri);
      final resp = await req.close();
      if (resp.statusCode == 200) {
        final bytes = await consolidateHttpClientResponseBytes(resp);
        await out.writeAsBytes(bytes);
        return out;
      }
      throw Exception('Failed to download product image (${resp.statusCode})');
    }

    // Asset fallback
    return _getGarmentFileFromAsset(path);
  }

  Future<void> generateTryOn() async {
    if (userImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload your photo first.')),
      );
      return;
    }

    setState(() => loading = true);
    try {
      final garmentFile = await _getGarmentFile(widget.outfit.imagePath);
      final detailed = await tryOnService.generateTryOnDetailed(
        personImage: userImage!,
        productImage: garmentFile,
      );

      Uint8List? bytes = detailed?.imageBytes;
      generatedImageUrl = null;

      // If API returned only a URL, fetch the bytes
      if (bytes == null && detailed?.imageUrl != null) {
        try {
          final uri = Uri.parse(detailed!.imageUrl!);
          // Try with and without auth headers
          http.Response resp = await http.get(uri, headers: {'Accept': 'image/*'});
          if (resp.statusCode != 200 || resp.bodyBytes.isEmpty) {
            resp = await http.get(uri, headers: {'Accept': 'image/*'});
          }
          if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
            bytes = resp.bodyBytes;
          }
        } catch (_) {}
        // Even if download failed, remember URL to display in UI
        generatedImageUrl = detailed?.imageUrl;
        // Auto-fill the manual URL field for convenience
        if (generatedImageUrl != null && generatedImageUrl!.isNotEmpty) {
          _urlController.text = generatedImageUrl!;
        }
      }

      // If bytes are available but the service also provided a URL, keep the field in sync
      if (bytes != null && detailed?.imageUrl != null && detailed!.imageUrl!.isNotEmpty) {
        _urlController.text = detailed.imageUrl!;
      }

      if (bytes != null) {
        setState(() => generatedImage = bytes);
        final savedPath = await _saveGeneratedImage(bytes);
        await _saveTryOnHistory(savedPath);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Try-on saved to history.')),
        );
      } else if (generatedImageUrl != null) {
        // Show via network (no save if download failed)
        setState(() => generatedImage = null);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Showing online result preview. You can Save to download.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to generate try-on.')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() => loading = false);
    }
  }

  Future<String> _saveGeneratedImage(Uint8List imageBytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/tryon_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(imageBytes);
    return file.path;
  }

  Future<void> _saveTryOnHistory(String path) async {
    await db.addTryOnHistory(TryOnHistory(
      outfitId: widget.outfit.id,
      userImagePath: userImage!.path,
      generatedImagePath: path,
      triedAt: DateTime.now(),
    ));
  }

  Future<void> saveImageLocally() async {
    if (generatedImage != null) {
      final path = await _saveGeneratedImage(generatedImage!);
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('✅ Image saved: $path')));
      return;
    }
    if (generatedImageUrl != null) {
      try {
        final uri = Uri.parse(generatedImageUrl!);
        http.Response resp = await http.get(uri, headers: {'Accept': 'image/*'});
        if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
          final path = await _saveGeneratedImage(resp.bodyBytes);
          // ignore: use_build_context_synchronously
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('✅ Image saved: $path')));
          return;
        }
      } catch (_) {}
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not download image from URL.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color mainColor = const Color(0xFFB388FF);
    final Color accent = const Color(0xFF9575CD);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FF),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: mainColor,
        foregroundColor: Colors.white,
        title: Text('Try-On: ${widget.outfit.name}'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            // Outfit card
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: mainColor.withOpacity(0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: _buildOutfitImage(widget.outfit.imagePath),
              ),
            ),
            const SizedBox(height: 20),

            // User image upload area
            GestureDetector(
              onTap: pickUserImage,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutCubic,
                height: 160,
                width: 160,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: mainColor.withOpacity(0.4),
                    width: 3,
                  ),
                  gradient: LinearGradient(
                    colors: [mainColor.withOpacity(0.1), Colors.white],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: mainColor.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: userImage == null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.camera_alt,
                                size: 40, color: accent.withOpacity(0.7)),
                            const SizedBox(height: 8),
                            Text("Upload Photo",
                                style: TextStyle(
                                    color: accent, fontWeight: FontWeight.w600))
                          ],
                        ),
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(100),
                        child: Image.file(userImage!, fit: BoxFit.cover),
                      ),
              ),
            ),
            const SizedBox(height: 25),

            // Try-On button
            ElevatedButton.icon(
              onPressed: loading ? null : generateTryOn,
              icon: const Icon(Icons.auto_fix_high),
              label: Text(loading ? "Generating..." : "Generate Try-On"),
              style: ElevatedButton.styleFrom(
                backgroundColor: mainColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 40),
                textStyle: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 3,
              ),
            ),
            const SizedBox(height: 30),

            // Manual link input (fallback if API dashboard shows the link)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: mainColor.withOpacity(0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Have a result link from the dashboard?', style: TextStyle(color: accent, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _urlController,
                    decoration: const InputDecoration(
                      hintText: 'Paste https://view.tryon-api.com/...',
                      prefixIcon: Icon(Icons.link),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final v = _urlController.text.trim();
                        if (v.startsWith('http')) {
                          setState(() {
                            generatedImage = null;
                            generatedImageUrl = v;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Loaded link. Scroll to preview below.')),
                          );
                        }
                      },
                      icon: const Icon(Icons.visibility),
                      label: const Text('Load Link'),
                    ),
                  )
                ],
              ),
            ),

            if (loading)
              Column(
                children: [
                  CircularProgressIndicator(color: accent),
                  const SizedBox(height: 10),
                  Text("Processing your image...", style: TextStyle(color: accent)),
                ],
              ),

            if ((generatedImage != null || generatedImageUrl != null) && !loading) ...[
              const SizedBox(height: 25),
              Text("✨ Result Preview",
                  style: TextStyle(
                      color: accent,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3)),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: generatedImage != null
                    ? Image.memory(generatedImage!, fit: BoxFit.contain)
                    : SizedBox(
                        height: 220,
                        width: double.infinity,
                        child: Image.network(
                          generatedImageUrl!,
                          fit: BoxFit.contain,
                          errorBuilder: (c, e, s) => Container(
                            alignment: Alignment.center,
                            child: const Text('Unable to preview image URL'),
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: saveImageLocally,
                    icon: const Icon(Icons.download),
                    label: const Text("Save Result"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (generatedImageUrl != null)
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: generatedImageUrl!));
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Link copied. Open it in your browser.')),
                        );
                      },
                      icon: const Icon(Icons.link),
                      label: const Text('Copy Link'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOutfitImage(String path) {
    // Network
    if (path.startsWith('http')) {
      return Image.network(
        path,
        height: 200,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          height: 200,
          color: Colors.grey.shade200,
          alignment: Alignment.center,
          child: const Icon(Icons.broken_image, color: Colors.grey),
        ),
      );
    }
    // Local file
    try {
      final f = File(path);
      if (f.existsSync()) {
        return Image.file(
          f,
          height: 200,
          width: double.infinity,
          fit: BoxFit.cover,
        );
      }
    } catch (_) {}
    // Asset
    return Image.asset(
      path,
      height: 200,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Container(
        height: 200,
        color: Colors.grey.shade200,
        alignment: Alignment.center,
        child: const Icon(Icons.image_not_supported, color: Colors.grey),
      ),
    );
  }
}
