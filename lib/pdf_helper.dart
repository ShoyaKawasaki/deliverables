import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:printing/printing.dart';

class PdfHelper {
  /// PDFを生成して自動で開く
  static Future<void> generateAndOpenPdf({
    required BuildContext context,
    required String title,
    required String content,
  }) async {
    if (!context.mounted) return;

    // ローディング表示
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final pdf = pw.Document();
    pw.Font font;

    try {
      // PdfGoogleFontsを試す
      font = await PdfGoogleFonts.shipporiMinchoRegular();
    } catch (e) {
      // 失敗した場合はアセットフォントにフォールバック
      final fontData = await rootBundle.load(
        'assets/ShipporiMincho-Regular.ttf',
      );
      font = pw.Font.ttf(fontData);
    }

    // --- タグを取り除き赤文字を反映 ---
    final spans = <pw.TextSpan>[];
    final regex = RegExp(r'<赤文字>(.*?)</赤文字>'); // 赤文字タグ
    int lastIndex = 0;

    for (final match in regex.allMatches(content)) {
      // 黒文字部分
      if (match.start > lastIndex) {
        spans.add(
          pw.TextSpan(
            text: content.substring(lastIndex, match.start),
            style: pw.TextStyle(color: PdfColors.black, font: font),
          ),
        );
      }

      // 赤文字部分（タグは除去）
      spans.add(
        pw.TextSpan(
          text: match.group(1),
          style: pw.TextStyle(color: PdfColors.red, font: font),
        ),
      );

      lastIndex = match.end;
    }

    // 残りの黒文字
    if (lastIndex < content.length) {
      spans.add(
        pw.TextSpan(
          text: content.substring(lastIndex),
          style: pw.TextStyle(color: PdfColors.black, font: font),
        ),
      );
    }

    // PDFに追加
    pdf.addPage(
      pw.Page(
        build: (context) => pw.RichText(text: pw.TextSpan(children: spans)),
      ),
    );

    // PDF保存
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$title.pdf');
    await file.writeAsBytes(await pdf.save());

    if (!context.mounted) return;

    Navigator.pop(context); // ローディング閉じる
    await OpenFile.open(file.path); // PDF自動オープン
  }
}
