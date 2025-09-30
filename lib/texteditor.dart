import 'dart:io';
import 'package:flutter/material.dart';
import 'ocr.dart';
import 'database_helper.dart';
import 'editor.dart'; // EditableTextSpan + TextEditor

class TexteditorScreen extends StatefulWidget {
  final File imageFile;

  const TexteditorScreen({Key? key, required this.imageFile}) : super(key: key);

  @override
  _TexteditorScreenState createState() => _TexteditorScreenState();
}

class _TexteditorScreenState extends State<TexteditorScreen> {
  final TextEditor _textEditor = TextEditor();
  List<EditableTextSpan> _spans = [];
  bool _isEditingAll = false;
  final TextEditingController _fullTextController = TextEditingController();
  String _editableContent = '';

  @override
  void initState() {
    super.initState();
    _performOCR();
  }

  Future<void> _performOCR() async {
    final ocr = OCR();
    _editableContent = await ocr.extractText(widget.imageFile);
    _parseText();
  }

  void _parseText() {
    _spans = _textEditor
        .parseFormattedTextWithDialog(_editableContent, _showEditDialog)
        .cast<EditableTextSpan>();
    setState(() {});
  }

  void _showEditDialog(EditableTextSpan span) {
    final controller = TextEditingController(text: span.text);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(span.style?.color == Colors.red ? '赤文字を編集' : '黒文字を編集'),
        content: TextField(controller: controller),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _editableContent = _textEditor.updateSpanById(
                  _spans,
                  span.id,
                  controller.text,
                );
                _parseText();
                if (_isEditingAll) {
                  _fullTextController.text = _editableContent;
                }
              });
              Navigator.of(context).pop();
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  void _toggleEditMode() {
    setState(() {
      _isEditingAll = !_isEditingAll;
      if (_isEditingAll) {
        _fullTextController.text = _editableContent;
      } else {
        _editableContent = _fullTextController.text;
        _parseText();
      }
    });
  }

  Future<void> _saveTextToDatabase(String title) async {
    try {
      final dbHelper = DatabaseHelper();
      final textId = await dbHelper.saveTextDetails(title, _editableContent);

      final redWords = _spans
          .where((span) => span.style?.color == Colors.red)
          .map((span) => span.text ?? '')
          .toList();

      final blackWords = _spans
          .where((span) => span.style?.color == Colors.black)
          .map((span) => span.text ?? '')
          .toList();

      await dbHelper.saveRedWords(textId, redWords);
      await dbHelper.saveBlackWords(textId, blackWords);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('テキストを保存しました')));
      // ホーム画面に戻る
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('保存に失敗しました: $e')));
    }
  }

  void _showTitleInputDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('タイトルを入力してください'),
        content: TextField(controller: controller),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () {
              _saveTextToDatabase(controller.text);
              Navigator.of(context).pop();
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('OCR結果画面'),
        actions: [
          IconButton(
            icon: Icon(_isEditingAll ? Icons.edit_off : Icons.edit),
            onPressed: _toggleEditMode,
          ),
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _showTitleInputDialog,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _isEditingAll
            ? TextField(
                controller: _fullTextController,
                maxLines: null,
                onChanged: (v) => _editableContent = v,
              )
            : SingleChildScrollView(
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 16, color: Colors.black),
                    children: _spans,
                  ),
                ),
              ),
      ),
    );
  }
}
