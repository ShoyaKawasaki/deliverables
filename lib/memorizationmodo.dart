import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class MemoryModeScreen extends StatefulWidget {
  final String title;
  final String content;

  const MemoryModeScreen({Key? key, required this.title, required this.content})
    : super(key: key);

  @override
  _MemoryModeScreenState createState() => _MemoryModeScreenState();
}

class _MemoryModeScreenState extends State<MemoryModeScreen> {
  late String content; // 編集可能なcontentを保持
  late List<InlineSpan> _formattedTextSpans; // フォーマットされたテキストのスパン
  final Map<int, String> indexToRedWord = {}; // 番号と赤文字の対応を管理
  final Map<int, String> indexToNumber = {}; // 番号と赤文字の対応管理（逆方向）

  @override
  void initState() {
    super.initState();
    content = widget.content; // 初期コンテンツ
    _processContent(content); // コンテンツを処理して表示
  }

  // コンテンツ内の赤文字と黒文字を処理する
  void _processContent(String formattedText) {
    final List<InlineSpan> spans = [];
    final RegExp redTextPattern = RegExp(r'<赤文字>(.*?)</赤文字>'); // 赤文字タグの正規表現
    int currentIndex = 0;
    int number = 1;

    for (final match in redTextPattern.allMatches(formattedText)) {
      final start = match.start;
      final end = match.end;
      final redWord = match.group(1)!;

      // 黒文字部分を追加
      if (currentIndex < start) {
        spans.add(
          TextSpan(
            text: formattedText.substring(currentIndex, start),
            style: const TextStyle(color: Colors.black),
          ),
        );
      }

      // 番号を追加し、対応する赤文字を追跡
      final spanIndex = spans.length; // 現在のスパンリストのインデックス
      indexToRedWord[spanIndex] = redWord;
      indexToNumber[spanIndex] = '$number'; // 番号も保存

      spans.add(
        TextSpan(
          text: '[$number]', // 番号を表示
          style: const TextStyle(color: Colors.blue),
          recognizer: TapGestureRecognizer()
            ..onTap = () {
              _revealRedWord(spanIndex, redWord); // 番号タップ時に赤文字を表示
            },
        ),
      );

      currentIndex = end;
      number++;
    }

    // 最後の黒文字部分を追加
    if (currentIndex < formattedText.length) {
      spans.add(
        TextSpan(
          text: formattedText.substring(currentIndex),
          style: const TextStyle(color: Colors.black),
        ),
      );
    }

    // 完成したテキストスパンを反映
    setState(() {
      _formattedTextSpans = spans;
    });
  }

  // 番号をタップした時に赤文字を表示する関数
  void _revealRedWord(int index, String redWord) {
    setState(() {
      final newSpans = List<InlineSpan>.from(_formattedTextSpans);

      // 番号を赤文字に変更
      newSpans[index] = TextSpan(
        text: redWord, // 赤文字を表示
        style: const TextStyle(color: Colors.red),
        recognizer: TapGestureRecognizer()
          ..onTap = () {
            _revealNumber(index, redWord); // 赤文字をタップで番号に戻す
          },
      );

      _formattedTextSpans = newSpans;
    });
  }

  // 赤文字をタップした時に番号に戻す関数
  void _revealNumber(int index, String redWord) {
    setState(() {
      final newSpans = List<InlineSpan>.from(_formattedTextSpans);

      // 番号に戻す
      newSpans[index] = TextSpan(
        text: '[${indexToNumber[index]}]', // 番号を表示
        style: const TextStyle(color: Colors.blue),
        recognizer: TapGestureRecognizer()
          ..onTap = () {
            _revealRedWord(index, redWord); // 番号をタップで赤文字に戻す
          },
      );

      _formattedTextSpans = newSpans;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title), // タイトルを表示
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(
                fontSize: 16,
                color: Colors.black,
              ), // 基本の文字色
              children: _formattedTextSpans,
            ),
          ),
        ),
      ),
    );
  }
}
