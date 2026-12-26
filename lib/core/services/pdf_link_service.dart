import 'package:url_launcher/url_launcher.dart';

/// PDF içindeki dış bağlantıları açar; testlerde sahte uygulamayla değişir.
abstract class PdfLinkService {
  Future<bool> openUrl(String url);
}

/// Yalnızca güvenli dış bağlantı şemalarını sistem tarayıcısına/e-posta
/// uygulamasına devreder.
class DevicePdfLinkService implements PdfLinkService {
  const DevicePdfLinkService();

  static const Set<String> _allowedSchemes = <String>{
    'http',
    'https',
    'mailto',
    'tel',
  };

  @override
  Future<bool> openUrl(String url) async {
    final Uri? uri = Uri.tryParse(url.trim());
    if (uri == null || !_allowedSchemes.contains(uri.scheme.toLowerCase())) {
      return false;
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
