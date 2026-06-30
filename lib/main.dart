// import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tflite_v2/tflite_v2.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

const String GEMINI_API_KEY =
    "AIzaSyBW8MIlOs7nO4dsr4oMERdf8NnXgx3yqw8"; // Thay thế bằng API key của bạn

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.green,
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.lightGreen.shade50,
      ),
      home: ImagePickerDemo(),
    );
  }
}

class ImagePickerDemo extends StatefulWidget {
  @override
  _ImagePickerDemoState createState() => _ImagePickerDemoState();
}

class _ImagePickerDemoState extends State<ImagePickerDemo> {
  final ImagePicker _picker = ImagePicker();
  XFile? _image;
  File? file;
  var _recognitions;
  var v = "";
  var geminiAnalysis = "";
  bool isLoadingGemini = false;
  // var dataList = [];
  @override
  void initState() {
    super.initState();
    loadmodel().then((value) {
      setState(() {});
    });
  }

  loadmodel() async {
    await Tflite.loadModel(
      model: "assets/model_unquant.tflite",
      labels: "assets/labels.txt",
    );
  }

  Future<void> analyzeFlowerWithGemini(String flowerName) async {
    if (GEMINI_API_KEY == "YOUR_GEMINI_API_KEY_HERE") {
      setState(() {
        geminiAnalysis = "⚠️ Vui lòng thay thế API key trong code!";
      });
      return;
    }

    setState(() {
      isLoadingGemini = true;
      geminiAnalysis = "Đang phân tích...";
    });

    try {
      final model = GenerativeModel(
        model: 'gemini-3-flash-preview',
        apiKey: GEMINI_API_KEY,
      );

      final prompt = '''Phân tích chi tiết về loại hoa: $flowerName

Vui lòng cung cấp thông tin về:
1. Tên khoa học
2. Đặc điểm ngoại hình (màu sắc, hình dáng, kích thước)
3. Môi trường sống tự nhiên
4. Cách chăm sóc (ánh sáng, nước, nhiệt độ, đất)
5. Ý nghĩa, biểu tượng của loài hoa này
6. Thời kỳ nở hoa
7. Những điều thú vị khác

Hãy trả lời bằng tiếng Việt, ngắn gọn và dễ hiểu.''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      setState(() {
        geminiAnalysis = response.text ?? "Không thể phân tích";
        isLoadingGemini = false;
      });
    } catch (e) {
      setState(() {
        geminiAnalysis = "Lỗi: ${e.toString()}";
        isLoadingGemini = false;
      });
    }
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    setState(() {
      _image = image;
      file = File(image!.path);
    });
    detectimage(file!);
    Navigator.of(context).pop();
  }

  Future<void> _pickCam() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.camera);
    setState(() {
      _image = image;
      file = File(image!.path);
    });
    detectimage(file!);
    Navigator.of(context).pop();
  }

  Future detectimage(File image) async {
    int startTime = new DateTime.now().millisecondsSinceEpoch;
    var recognitions = await Tflite.runModelOnImage(
      path: image.path,
      numResults: 6,
      threshold: 0.05,
      imageMean: 127.5,
      imageStd: 127.5,
    );
    setState(() {
      _recognitions = recognitions;
      v = recognitions.toString();
      // dataList = List<Map<String, dynamic>>.from(jsonDecode(v));
    });
    print("//////////////////////////////////////////////////");
    print(_recognitions);
    // print(dataList);
    print("//////////////////////////////////////////////////");
    int endTime = new DateTime.now().millisecondsSinceEpoch;
    print("Inference took ${endTime - startTime}ms");

    // Lấy tên hoa được nhận diện với độ tin cậy cao nhất
    if (recognitions != null && recognitions.isNotEmpty) {
      try {
        var topResult = recognitions[0];
        String flowerName = topResult['label'] ?? "Hoa";
        await analyzeFlowerWithGemini(flowerName);
      } catch (e) {
        print("Error extracting flower name: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text('Phân loại hoa'),
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                if (_image != null)
                  Image.file(
                    File(_image!.path),
                    height: 250,
                    width: 250,
                    fit: BoxFit.cover,
                  )
                else
                  const CircleAvatar(
                    radius: 150,
                    backgroundImage: AssetImage("assets/e1.jpg"),
                  ),
                const SizedBox(height: 20),
                const SizedBox(
                  width: 250,
                  height: 40,
                  child: Card(
                    margin: EdgeInsets.symmetric(horizontal: double.minPositive),
                    child: Center(child: Text('KẾT QUẢ')),
                  ),
                ),
                SizedBox(height: 20),
                Card(child: Center(child: Text(v))),
                SizedBox(height: 20),
                if (isLoadingGemini)
                  const CircularProgressIndicator()
                else if (geminiAnalysis.isNotEmpty)
                  Card(
                    elevation: 4,
                    child: Container(
                      padding: EdgeInsets.all(12),
                      width: double.infinity,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Phân tích chi tiết từ Gemini:',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          SizedBox(height: 10),
                          Text(geminiAnalysis),
                        ],
                      ),
                    ),
                  ),
                SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () {
                    showModalBottomSheet(
                      backgroundColor: Colors.white,
                      context: context,
                      builder: (BuildContext content) {
                        return Container(
                          height: 240,
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            children: [
                              SizedBox(height: 15),
                              SizedBox(
                                height: 70,
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: _pickCam,
                                  icon: Icon(Icons.camera),
                                  label: const Text('Camera'),
                                ),
                              ),
                              SizedBox(height: 15),
                              SizedBox(
                                height: 70,
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: _pickImage,
                                  icon: Icon(Icons.photo_library),
                                  label: const Text('Thư viện'),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                  icon: Icon(Icons.add_a_photo),
                  label: Text('Chọn ảnh'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
