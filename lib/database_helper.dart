import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  Database? _database;

  DatabaseHelper._internal();

  // データベースを削除する関数
  Future<void> deleteDatabaseFile() async {
    final path = await getDatabasesPath();
    final dbPath = join(path, 'library.db'); // 'library.db' は削除するデータベースの名前

    // データベースを削除
    await deleteDatabase(dbPath);
    print('データベースが削除されました');
  }

  // データベースへの接続を取得
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  // データベースの初期化
  Future<Database> _initDatabase() async {
    final path = await getDatabasesPath();
    final dbPath = join(path, 'library.db');

    return openDatabase(
      dbPath,
      version: 3, // バージョンを2に設定
      onCreate: (db, version) async {
        // 初回作成時のテーブル作成
        await db.execute('''
         CREATE TABLE texts(
           id INTEGER PRIMARY KEY AUTOINCREMENT,
           title TEXT,
           content TEXT
         )
       ''');
        await db.execute('''
         CREATE TABLE red_words(
           id INTEGER PRIMARY KEY AUTOINCREMENT,
           text_id INTEGER,
           word TEXT,
           FOREIGN KEY(text_id) REFERENCES texts(id) ON DELETE CASCADE
         )
       ''');
        await db.execute('''
         CREATE TABLE black_words(
           id INTEGER PRIMARY KEY AUTOINCREMENT,
           text_id INTEGER,
           word TEXT,
           FOREIGN KEY(text_id) REFERENCES texts(id) ON DELETE CASCADE
         )
       ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // スキーマ変更（マイグレーション処理）
        if (oldVersion < 2) {
          // バージョン1から2にアップグレードした場合
          await db.execute('''
           CREATE TABLE black_words(
             id INTEGER PRIMARY KEY AUTOINCREMENT,
             text_id INTEGER,
             word TEXT,
             FOREIGN KEY(text_id) REFERENCES texts(id) ON DELETE 
CASCADE
           )
         ''');
        }
      },
    );
  }

  // テキスト本体を保存
  Future<int> saveTextDetails(String title, String content) async {
    final db = await database;
    return await db.insert('texts', {
      'title': title,
      'content': content,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // 赤文字を保存
  Future<void> saveRedWords(int textId, List<String> redWords) async {
    final db = await database;
    for (final word in redWords) {
      await db.insert('red_words', {'text_id': textId, 'word': word});
    }
  }

  // 黒文字を保存
  Future<void> saveBlackWords(int textId, List<String> blackWords) async {
    final db = await database;
    for (final word in blackWords) {
      await db.insert('black_words', {'text_id': textId, 'word': word});
    }
  }

  // タイトルに対応する赤文字を取得
  Future<List<String>> getRedWordsByTextId(int textId) async {
    final db = await database;
    final result = await db.query(
      'red_words',
      where: 'text_id = ?',
      whereArgs: [textId],
    );
    return result.map((row) => row['word'] as String).toList();
  }

  // タイトルに対応する黒文字を取得
  Future<List<String>> getBlackWordsByTextId(int textId) async {
    final db = await database;
    final result = await db.query(
      'black_words',
      where: 'text_id = ?',
      whereArgs: [textId],
    );
    return result.map((row) => row['word'] as String).toList();
  }

  // 全タイトルを取得
  Future<List<Map<String, dynamic>>> getAllTitles() async {
    final db = await database;
    return await db.query('texts', columns: ['id', 'title']);
  }

  // テキスト詳細を取得
  Future<Map<String, dynamic>> getTextDetails(int textId) async {
    final db = await database;
    final result = await db.query(
      'texts',
      where: 'id = ?',
      whereArgs: [textId],
    );
    return result.isNotEmpty ? result.first : {};
  }

  // タイトルを更新する関数
  Future<int> updateTitle(int id, String newTitle) async {
    final db = await database;
    return await db.update(
      'texts',
      {'title': newTitle},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  //データの更新
  Future<int> updateText(int id, String newContent) async {
    final db = await database;
    return await db.update(
      'texts',
      {'content': newContent},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // 指定したテキストを削除
  Future<void> deleteText(int textId) async {
    final db = await database;

    // 赤文字と黒文字も削除する
    await db.delete('red_words', where: 'text_id = ?', whereArgs: [textId]);
    await db.delete('black_words', where: 'text_id = ?', whereArgs: [textId]);

    // テキスト本体を削除
    await db.delete('texts', where: 'id = ?', whereArgs: [textId]);
    print('テキスト $textId が削除されました');
  }
}
