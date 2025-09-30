import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;

class OCR {
  // OCR処理を実行し、赤文字と黒文字を区別してテキスト化
  Future<String> extractText(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);

    final textRecognizer = TextRecognizer(
      script: TextRecognitionScript.japanese,
    );

    final RecognizedText recognizedText = await textRecognizer.processImage(
      inputImage,
    );

    final img.Image? image = img.decodeImage(imageFile.readAsBytesSync());

    final formattedText = _formatTextWithColors(recognizedText, image);

    textRecognizer.close();

    return formattedText;
  }

  // テキストを赤文字と黒文字でフォーマット（改行も保持）
  String _formatTextWithColors(
    RecognizedText recognizedText,
    img.Image? image,
  ) {
    StringBuffer buffer = StringBuffer();

    for (TextBlock block in recognizedText.blocks) {
      for (TextLine line in block.lines) {
        for (TextElement element in line.elements) {
          final text = element.text;
          final rect = element.boundingBox;

          final textColor = _detectTextColor(image, rect);

          if (textColor == Colors.red) {
            buffer.write('<赤文字>$text</赤文字>');
          } else {
            buffer.write(text);
          }
        }
        // ここで改行を追加して段落のレイアウトをなるべく再現
        buffer.write('\n');
      }
      buffer.write('\n'); // ブロックごとにも改行
    }
    return buffer.toString();
  }

  // HSV判定で赤文字を検出（彩度0.3以上、明度0.2以上、色相30°以内）
  Color _detectTextColor(img.Image? image, Rect rect) {
    if (image == null) return Colors.black;

    for (int x = rect.left.toInt(); x < rect.right.toInt(); x += 5) {
      for (int y = rect.top.toInt(); y < rect.bottom.toInt(); y += 5) {
        if (x < 0 || y < 0 || x >= image.width || y >= image.height) continue;

        final pixel = image.getPixel(x, y);
        final r = pixel.r / 255.0;
        final g = pixel.g / 255.0;
        final b = pixel.b / 255.0;

        final maxVal = [r, g, b].reduce((a, b) => a > b ? a : b);
        final minVal = [r, g, b].reduce((a, b) => a < b ? a : b);
        final delta = maxVal - minVal;

        double h = 0;
        double s = 0;
        double v = maxVal;

        if (delta != 0) {
          s = delta / maxVal;

          if (maxVal == r) {
            h = 60 * (((g - b) / delta) % 6);
          } else if (maxVal == g) {
            h = 60 * (((b - r) / delta) + 2);
          } else {
            h = 60 * (((r - g) / delta) + 4);
          }
        }
        if (h < 0) h += 360;

        // 赤色の範囲を判定（色相30°以内、彩度0.3以上、明度0.2以上）
        if (((h >= 0 && h <= 30) || (h >= 330 && h <= 360)) &&
            s >= 0.3 &&
            v >= 0.2) {
          return Colors.red;
        }
      }
    }

    return Colors.black; // デフォルトで黒文字
  }
}
