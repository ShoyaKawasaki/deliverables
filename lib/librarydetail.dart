import 'package:flutter/material.dart';
import 'editor.dart';
import 'database_helper.dart';

class LibraryDetailScreen extends StatefulWidget {
  final int id;
  final String title;
  final String content;

  const LibraryDetailScreen({
    Key? key,
    required this.id,
    required this.title,
    required this.content,
  }) : super(key: key);

  @override
  _LibraryDetailScreenState createState() => _LibraryDetailScreenState();
}

class _LibraryDetailScreenState extends State<LibraryDetailScreen> {
  late TextEditor _textEditor;
  late List<EditableTextSpan> _spans; // EditableTextSpan に統一
  bool _isEditingAll = false;
  late TextEditingController _fullTextController;
  String _editableContent = '';

  @override
  void initState() {
    super.initState();
    _textEditor = TextEditor();
    _editableContent = widget.content;
    _fullTextController = TextEditingController(text: _editableContent);
    _updateSpans();
  }

  // _editableContent からリッチテキスト生成
  void _updateSpans() {
    _spans = _textEditor
        .parseFormattedTextWithDialog(_editableContent, _showEditDialog)
        .cast<EditableTextSpan>();
    setState(() {}); // 画面に反映
  }

  // 個別編集用ダイアログ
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
            onPressed: () async {
              // UUID ベースで置換
              setState(() {
                _editableContent = _textEditor.updateSpanById(
                  _spans,
                  span.id,
                  controller.text,
                );
                _updateSpans();
                if (_isEditingAll) {
                  _fullTextController.text = _editableContent;
                }
              });

              await _saveToDatabase();
              Navigator.of(context).pop();
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  // 全体編集モード切替
  void _toggleEditMode() {
    setState(() {
      _isEditingAll = !_isEditingAll;
      if (_isEditingAll) {
        _fullTextController.text = _editableContent;
      } else {
        _editableContent = _fullTextController.text;
        _updateSpans(); // UI更新
        _saveToDatabase(); // DB保存
      }
    });
  }

  // データベース保存（赤文字・黒文字の情報は無視）
  Future<void> _saveToDatabase() async {
    final dbHelper = DatabaseHelper();
    await dbHelper.updateText(widget.id, _editableContent);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('保存しました')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: Icon(_isEditingAll ? Icons.edit_off : Icons.edit),
            onPressed: _toggleEditMode,
          ),
          IconButton(icon: const Icon(Icons.save), onPressed: _saveToDatabase),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _isEditingAll
            ? TextField(
                controller: _fullTextController,
                maxLines: null,
                onChanged: (v) => _editableContent = v,
                decoration: const InputDecoration(border: OutlineInputBorder()),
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
