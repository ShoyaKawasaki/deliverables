import 'package:flutter/material.dart';
import 'main.dart';
import 'database_helper.dart';
import 'librarydetail.dart';
import 'memorization.dart';
import 'pdf_helper.dart'; // 先ほど作ったPdfHelperをインポート

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  _LibraryScreenState createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late Future<List<Map<String, dynamic>>> _titles;
  int _selectedIndex = 3;
  @override
  void initState() {
    super.initState();
    _titles = _getTitles();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
      if (index == 0) {
        // ホーム画面に戻る
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
          (route) => false, // 既存の画面をすべて破棄
        );
      } else if (index == 1) {
        GalleryHelper.pickImageFromGallery(context);
      } else if (index == 2) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MemorizationScreen()),
        );
      } else if (index == 3) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const LibraryScreen()),
        );
      }
    });
  }

  Future<List<Map<String, dynamic>>> _getTitles() async {
    return await DatabaseHelper().getAllTitles();
  }

  Future<void> _renameTitle(int textId, String oldTitle) async {
    final controller = TextEditingController(text: oldTitle);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('タイトルを変更'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: '新しいタイトル'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('変更'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      await DatabaseHelper().updateTitle(textId, result);
      setState(() {
        _titles = _getTitles();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ライブラリ'), backgroundColor: Colors.blue),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _titles,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError)
            return Center(child: Text('エラーが発生しました: ${snapshot.error}'));
          if (!snapshot.hasData || snapshot.data!.isEmpty)
            return const Center(child: Text('保存されたデータはありません'));

          return ListView.builder(
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              final title = snapshot.data![index]['title'];
              final textId = snapshot.data![index]['id'];

              return Dismissible(
                key: Key(textId.toString()),
                onDismissed: (direction) async {
                  await DatabaseHelper().deleteText(textId);
                  setState(() {
                    _titles = _getTitles();
                  });
                },
                background: Container(
                  color: Colors.blue,
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                child: ListTile(
                  tileColor: Colors.blue[50],
                  title: Text(
                    title,
                    style: const TextStyle(color: Colors.blue),
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      final textDetails = await DatabaseHelper().getTextDetails(
                        textId,
                      );
                      final content = textDetails['content'] ?? '';

                      if (value == 'rename') {
                        _renameTitle(textId, title);
                      } else if (value == 'pdf') {
                        // ← PdfHelperを使ってPDF生成
                        await PdfHelper.generateAndOpenPdf(
                          context: context,
                          title: title,
                          content: content,
                        );
                      } else if (value == 'delete') {
                        // 確認ダイアログ
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('削除の確認'),
                            content: const Text('本当に削除しますか？'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('キャンセル'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('削除'),
                              ),
                            ],
                          ),
                        );

                        if (confirm == true) {
                          await DatabaseHelper().deleteText(textId);
                          setState(() {
                            _titles = _getTitles();
                          });
                        }
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'rename', child: Text('タイトル変更')),
                      PopupMenuItem(value: 'pdf', child: Text('PDF化')),
                      PopupMenuItem(value: 'delete', child: Text('削除')), // ← 追加
                    ],
                  ),
                  onTap: () async {
                    final textDetails = await DatabaseHelper().getTextDetails(
                      textId,
                    );
                    final content = textDetails['content'] ?? '';

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => LibraryDetailScreen(
                          title: title,
                          content: content,
                          id: textId,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),

      // 下部ナビゲーションバー
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        backgroundColor: Colors.blue,
        selectedItemColor: Colors.black,
        unselectedItemColor: Colors.white,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "ホーム"),
          BottomNavigationBarItem(
            icon: Icon(Icons.photo_library),
            label: "ギャラリー",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.memory), label: "暗記モード"),
          BottomNavigationBarItem(
            icon: Icon(Icons.library_books),
            label: "ライブラリ",
          ),
        ],
      ),
    );
  }
}
