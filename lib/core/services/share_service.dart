import 'package:share_plus/share_plus.dart';

/// #36'ya hazırlık: resim nesnesini sistem paylaşım sayfasına verir.
abstract class ShareService {
  Future<void> shareFile({required String path, String? text});
}

class DeviceShareService implements ShareService {
  const DeviceShareService();

  @override
  Future<void> shareFile({required String path, String? text}) async {
    await SharePlus.instance.share(
      ShareParams(files: <XFile>[XFile(path)], text: text),
    );
  }
}
