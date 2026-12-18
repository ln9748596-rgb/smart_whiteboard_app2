import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

const _geminiUrl =
    'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';
const _supportedImageTypes = {
  'image/jpeg',
  'image/png',
  'image/webp',
  'image/heic',
  'image/heif',
};

void main() {
  runApp(const SmartWhiteboardApp());
}

class SmartWhiteboardApp extends StatelessWidget {
  const SmartWhiteboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'السبورة الذكية',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const WhiteboardPage(),
    );
  }
}

class WhiteboardPage extends StatefulWidget {
  const WhiteboardPage({super.key});

  @override
  State<WhiteboardPage> createState() => _WhiteboardPageState();
}

class _WhiteboardPageState extends State<WhiteboardPage> {
  final _picker = ImagePicker();
  final _apiKeyController = TextEditingController();
  Uint8List? _imageBytes;
  String? _imageMimeType;
  String _answer = '';
  bool _isLoading = false;

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (image == null) return;

      final bytes = await image.readAsBytes();
      final mimeType = _resolveMimeType(image);
      if (mimeType == null) {
        throw const FormatException('صيغة الصورة غير مدعومة.');
      }

      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _imageMimeType = mimeType;
        _answer = '';
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _answer = 'تعذر اختيار الصورة: $error');
    }
  }

  String? _resolveMimeType(XFile image) {
    final mimeType = image.mimeType?.toLowerCase();
    if (mimeType != null && _supportedImageTypes.contains(mimeType)) {
      return mimeType;
    }

    final extension = image.name.split('.').last.toLowerCase();
    return switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' => 'image/heic',
      'heif' => 'image/heif',
      _ => null,
    };
  }

  String _errorFromResponse(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map<String, dynamic>) {
        final error = body['error'];
        if (error is Map<String, dynamic> && error['message'] is String) {
          return error['message'] as String;
        }
      }
    } on FormatException {
      // Use the HTTP status when the server didn't return JSON.
    }

    return 'فشل الطلب (HTTP ${response.statusCode}).';
  }

  Future<void> _analyzeImage() async {
    final imageBytes = _imageBytes;
    final mimeType = _imageMimeType;
    final apiKey = _apiKeyController.text.trim();

    if (imageBytes == null || mimeType == null) {
      setState(() => _answer = 'اختر صورة للسبورة أولاً.');
      return;
    }
    if (apiKey.isEmpty) {
      setState(() => _answer = 'أدخل مفتاح Gemini API للتحليل.');
      return;
    }

    setState(() {
      _isLoading = true;
      _answer = '';
    });

    try {
      final response = await http
          .post(
            Uri.parse(_geminiUrl),
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {
                      'text':
                          'اقرأ النص والمحتوى المكتوب في صورة السبورة هذه ورتبه بشكل واضح.',
                    },
                    {
                      'inline_data': {
                        'mime_type': mimeType,
                        'data': base64Encode(imageBytes),
                      },
                    },
                  ],
                },
              ],
            }),
          )
          .timeout(const Duration(seconds: 60));

      if (!mounted) return;
      if (response.statusCode != 200) {
        setState(() => _answer = _errorFromResponse(response));
        return;
      }

      final body = jsonDecode(utf8.decode(response.bodyBytes));
      final text = _textFromResponse(body);
      setState(() {
        _answer = text ?? 'لم تُرجع الخدمة نصاً. حاول بصورة أوضح.';
      });
    } on http.ClientException catch (error) {
      if (mounted) setState(() => _answer = 'تعذر الاتصال بالخدمة: $error');
    } on FormatException catch (error) {
      if (mounted) setState(() => _answer = 'تعذر قراءة النتيجة: $error');
    } on Exception catch (error) {
      if (mounted) setState(() => _answer = 'حدث خطأ أثناء التحليل: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String? _textFromResponse(Object? body) {
    if (body is! Map<String, dynamic>) return null;
    final candidates = body['candidates'];
    if (candidates is! List || candidates.isEmpty) return null;

    final candidate = candidates.first;
    if (candidate is! Map<String, dynamic>) return null;
    final content = candidate['content'];
    if (content is! Map<String, dynamic>) return null;
    final parts = content['parts'];
    if (parts is! List) return null;

    for (final part in parts) {
      if (part is Map<String, dynamic> && part['text'] is String) {
        return part['text'] as String;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('السبورة الذكية')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _apiKeyController,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'مفتاح Gemini API',
                helperText: 'يُستخدم أثناء الجلسة فقط ولا يُحفظ في التطبيق.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            if (_imageBytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  _imageBytes!,
                  height: 280,
                  fit: BoxFit.contain,
                ),
              )
            else
              Container(
                height: 280,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.indigo.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('لم يتم اختيار صورة'),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isLoading
                        ? null
                        : () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('الكاميرا'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isLoading
                        ? null
                        : () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('المعرض'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _isLoading ? null : _analyzeImage,
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(_isLoading ? 'جارٍ التحليل...' : 'تحليل الصورة'),
            ),
            if (_answer.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SelectableText(_answer),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
