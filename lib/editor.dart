import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

/// 一意ID付きの編集可能TextSpan
class EditableTextSpan extends TextSpan {
  final String id; // 一意なID

  EditableTextSpan({
    required this.id,
    required String text,
    required Color color,
    GestureRecognizer? recognizer,
  }) : super(
         text: text,
         style: TextStyle(color: color),
         recognizer: recognizer,
       );

  Color get color => style?.color ?? Colors.black;
}

/// テキスト編集・解析クラス
class TextEditor {
  final RegExp _redTextPattern = RegExp(r'<赤文字>(.*?)</赤文字>');
  final Uuid _uuid = Uuid();

  /// ダイアログ用：単語別にタップ可能な EditableTextSpan を生成
  List<EditableTextSpan> parseFormattedTextWithDialog(
    String formattedText,
    void Function(EditableTextSpan span) onTapSpan,
  ) {
    final spans = <EditableTextSpan>[];
    int currentIndex = 0;

    for (final match in _redTextPattern.allMatches(formattedText)) {
      final start = match.start;
      final end = match.end;
      final redWord = match.group(1)!;

      // 黒文字部分
      if (currentIndex < start) {
        spans.addAll(
          _addWordSpans(
            formattedText.substring(currentIndex, start),
            Colors.black,
            onTapSpan,
          ),
        );
      }

      // 赤文字部分
      spans.addAll(_addWordSpans(redWord, Colors.red, onTapSpan));

      currentIndex = end;
    }

    // 残りの黒文字
    if (currentIndex < formattedText.length) {
      spans.addAll(
        _addWordSpans(
          formattedText.substring(currentIndex),
          Colors.black,
          onTapSpan,
        ),
      );
    }

    return spans;
  }

  /// 単語ごとに EditableTextSpan を作成
  List<EditableTextSpan> _addWordSpans(
    String text,
    Color color,
    void Function(EditableTextSpan span) onTapSpan,
  ) {
    final spans = <EditableTextSpan>[];
    final regex = RegExp(r'(\s+)'); // 空白や改行をキャプチャ
    int lastIndex = 0;

    for (final match in regex.allMatches(text)) {
      // 単語部分
      if (lastIndex < match.start) {
        final word = text.substring(lastIndex, match.start);
        if (word.isNotEmpty) {
          final id = _uuid.v4();
          spans.add(
            EditableTextSpan(
              id: id,
              text: word,
              color: color,
              recognizer: TapGestureRecognizer()
                ..onTap = () => onTapSpan(
                  EditableTextSpan(id: id, text: word, color: color),
                ),
            ),
          );
        }
      }

      // 空白や改行部分も EditableTextSpan に（タップ不可）
      final space = text.substring(match.start, match.end);
      spans.add(
        EditableTextSpan(
          id: _uuid.v4(),
          text: space,
          color: color,
          recognizer: null,
        ),
      );

      lastIndex = match.end;
    }

    // 残りの単語
    if (lastIndex < text.length) {
      final word = text.substring(lastIndex);
      if (word.isNotEmpty) {
        final id = _uuid.v4();
        spans.add(
          EditableTextSpan(
            id: id,
            text: word,
            color: color,
            recognizer: TapGestureRecognizer()
              ..onTap = () =>
                  onTapSpan(EditableTextSpan(id: id, text: word, color: color)),
          ),
        );
      }
    }

    return spans;
  }

  /// 全体編集モード用：id付き EditableTextSpan を生成
  List<EditableTextSpan> parseFormattedText(
    String formattedText,
    void Function(String id, String newText) onUpdate,
  ) {
    final spans = <EditableTextSpan>[];
    int currentIndex = 0;

    for (final match in _redTextPattern.allMatches(formattedText)) {
      final start = match.start;
      final end = match.end;
      final redWord = match.group(1)!;

      // 黒文字
      if (currentIndex < start) {
        spans.add(
          _createEditableSpan(
            _uuid.v4(),
            formattedText.substring(currentIndex, start),
            Colors.black,
            onUpdate,
          ),
        );
      }

      // 赤文字
      spans.add(_createEditableSpan(_uuid.v4(), redWord, Colors.red, onUpdate));

      currentIndex = end;
    }

    // 残りの黒文字
    if (currentIndex < formattedText.length) {
      spans.add(
        _createEditableSpan(
          _uuid.v4(),
          formattedText.substring(currentIndex),
          Colors.black,
          onUpdate,
        ),
      );
    }

    return spans;
  }

  /// EditableTextSpan 作成（全体編集用）
  EditableTextSpan _createEditableSpan(
    String id,
    String text,
    Color color,
    void Function(String id, String newText) onUpdate,
  ) {
    return EditableTextSpan(
      id: id,
      text: text,
      color: color,
      recognizer: TapGestureRecognizer()..onTap = () => onUpdate(id, text),
    );
  }

  /// idで文字列を置換
  String updateSpanById(
    List<EditableTextSpan> spans,
    String id,
    String newText,
  ) {
    final buffer = StringBuffer();

    for (var span in spans) {
      if (span.id == id) {
        if (span.color == Colors.red) {
          buffer.write('<赤文字>$newText</赤文字>');
        } else {
          buffer.write(newText);
        }
      } else {
        if (span.color == Colors.red) {
          buffer.write('<赤文字>${span.text}</赤文字>');
        } else {
          buffer.write(span.text);
        }
      }
    }

    return buffer.toString();
  }

  /// 保存用の文字列取得
  String getFormattedText(List<EditableTextSpan> spans) {
    final buffer = StringBuffer();
    for (var span in spans) {
      if (span.color == Colors.red) {
        buffer.write('<赤文字>${span.text}</赤文字>');
      } else {
        buffer.write(span.text);
      }
    }
    return buffer.toString();
  }
}
