import 'dart:io';
import 'package:image/image.dart' as img;

class ImageProcessor {
  ImageProcessor._();

  static Future<File> preprocess(File file) async {
    final bytes = await file.readAsBytes();
    img.Image? image = img.decodeImage(bytes);
    if (image == null) throw Exception('Gagal decode gambar');

    final size = image.width < image.height ? image.width : image.height;
    final x = (image.width - size) ~/ 2;
    final y = (image.height - size) ~/ 2;
    image = img.copyCrop(image, x: x, y: y, width: size, height: size);
    image = img.copyResize(image, width: 224, height: 224);

    final tempDir = Directory.systemTemp;
    final outputFile = File('${tempDir.path}/processed_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await outputFile.writeAsBytes(img.encodeJpg(image, quality: 90));
    return outputFile;
  }
}