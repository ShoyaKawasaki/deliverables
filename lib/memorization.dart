import 'package:flutter/material.dart';
import 'database_helper.dart'; // DatabaseHelperをインポート
import 'memorizationmodo.dart'; // MemoryModeScreenをインポート
import 'main.dart';
import 'library.dart';

class MemorizationScreen extends StatefulWidget {
  const MemorizationScreen({super.key});

  @override
  _MemorizationScreenState createState() => _MemorizationScreenState();
}

class _MemorizationScreenState extends State<MemorizationScreen> {
  late Future<List<Map<String, dynamic>>> _titles; // 非同期でタイトルを取得
  int _selectedIndex = 2;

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

  @override
  void initState() {
    super.initState();
    _titles = _getTitles(); // 初期化時にタイトルを取得
  }

  // データベースからタイトルを取得
  Future<List<Map<String, dynamic>>> _getTitles() async {
    return await DatabaseHelper().getAllTitles(); // DatabaseHelperを利用してタイトルを取得
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('暗記モード'),
        backgroundColor: Colors.blue, // アプリバーの背景色を青に変更
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        // 非同期で取得したタイトルを表示
        future: _titles,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('エラーが発生しました: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('保存されたデータはありません'));
          }

          // タイトルリストを表示
          return ListView.builder(
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              final title = snapshot.data![index]['title']; // タイトルを取得
              final textId = snapshot.data![index]['id']; // テキストIDを取得

              return ListTile(
                tileColor: Colors.blue[50], // リストアイテムの背景色を青基調に変更（薄い青）
                title: Text(
                  title,
                  style: TextStyle(
                    color: Colors.blue[800], // タイトル文字色を青系に変更
                  ),
                ),
                onTap: () async {
                  // タイトルがタップされた場合の処理
                  final textDetails = await DatabaseHelper().getTextDetails(
                    textId,
                  );
                  final content = textDetails['content'] ?? ''; // 内容を取得

                  // MemoryModeScreenに遷移
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MemoryModeScreen(
                        title: title,
                        content: content, // id: textId,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),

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
