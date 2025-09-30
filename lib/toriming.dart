import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:crop_your_image/crop_your_image.dart';
import 'package:path_provider/path_provider.dart';
import 'texteditor.dart'; // ThreeScreen がここにある想定

class Toriming extends StatefulWidget {
  final File imageFile;

  const Toriming({Key? key, required this.imageFile}) : super(key: key);

  @override
  _TorimingState createState() => _TorimingState();
}

class _TorimingState extends State<Toriming> {
  final _controller = CropController();

  bool _isLoading = true;
  Uint8List? _imageBytes;
  Uint8List? _croppedBytes;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    final bytes = await widget.imageFile.readAsBytes();
    setState(() {
      _imageBytes = bytes;
      _isLoading = false;
    });
  }

  Future<File?> _saveCroppedImage() async {
    if (_croppedBytes == null) return null;

    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/cropped.png');
    await file.writeAsBytes(_croppedBytes!);
    return file;
  }

  Future<void> _cropAndGo() async {
    if (_imageBytes == null) return;

    // crop() 実行後、onCropped コールバックが呼ばれるので
    // そこで ThreeScreen への遷移を行う
    _controller.crop();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('トリミング'),
        // 上部チェックマークは削除
      ),
      body: Stack(
        children: [
          Center(
            child: _imageBytes == null
                ? const Text('画像が読み込めませんでした')
                : Crop(
                    controller: _controller,
                    image: _imageBytes!,
                    onCropped: (result) async {
                      if (result is CropSuccess) {
                        _croppedBytes = result.croppedImage;
                        final savedFile = await _saveCroppedImage();
                        if (savedFile != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  TexteditorScreen(imageFile: savedFile),
                            ),
                          );
                        }
                      } else if (result is CropFailure) {
                        showDialog(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('エラー'),
                            content: Text('画像のトリミングに失敗しました: ${result.cause}'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('OK'),
                              ),
                            ],
                          ),
                        );
                      }
                    },
                  ),
          ),
          // 下中央にボタンを配置
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Center(
              child: ElevatedButton(
                onPressed: _cropAndGo,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue, // ← ボタンの背景を青に変更
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: const Text(
                  '実行',
                  style: TextStyle(fontSize: 18, color: Colors.white), // 文字は白に
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
