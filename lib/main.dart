import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:csv/csv.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'database/databaseHelper.dart';
import 'model/Student.dart';


void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SQLite Export',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const StudentPage(),
    );
  }
}




// --- 3. UI VA EKSPORT MANTIQI ---
class StudentPage extends StatefulWidget {
  const StudentPage({super.key});

  @override
  State<StudentPage> createState() => _StudentPageState();
}

class _StudentPageState extends State<StudentPage> {
  List<Student> students = [];
  final nameController = TextEditingController();
  final scoreController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  Future<void> _refreshData() async {
    final data = await DatabaseHelper.instance.getAll();
    setState(() => students = data);
  }

  // --- QO'SHISH YOKI TAHRIRLASH DIALOGI ---
  void _showForm(Student? student) {
    if (student != null) {
      nameController.text = student.name;
      scoreController.text = student.score.toString();
    } else {
      nameController.clear();
      scoreController.clear();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 15, right: 15, top: 15),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Ism Familiya')),
            TextField(controller: scoreController, decoration: const InputDecoration(labelText: 'Ball'), keyboardType: TextInputType.number),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                final s = Student(
                  id: student?.id,
                  name: nameController.text,
                  score: int.tryParse(scoreController.text) ?? 0,
                );
                if (student == null) {
                  await DatabaseHelper.instance.insert(s);
                } else {
                  await DatabaseHelper.instance.update(s);
                }
                Navigator.pop(context);
                _refreshData();
              },
              child: Text(student == null ? "Qo'shish" : "Saqlash"),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _saveFileToDevice(String fileName, List<int> bytes) async {
    // Faylni qayerga saqlashni tanlash oynasini ochadi
    String? outputFile = await FilePicker.platform.saveFile(
      dialogTitle: 'Faylni saqlash joyini tanlang',
      fileName: fileName,
    );

    if (outputFile != null) {
      final file = File(outputFile);
      await file.writeAsBytes(bytes);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Fayl muvaffaqiyatli saqlandi!")),
      );
    }
  }

  Future<bool> _requestPermission() async {
    if (Platform.isAndroid) {
      var status = await Permission.storage.request();
      if (status.isGranted) return true;

      // Android 13+ uchun
      var statusMedia = await Permission.manageExternalStorage.request();
      return statusMedia.isGranted;
    }
    return true;
  }

  Future<void> _saveAndShare(String fileName, List<int> bytes) async {
    // 1. Ruxsat olish
    await _requestPermission();

    Directory? directory;
    if (Platform.isAndroid) {
      // Android uchun bevosita Downloads papkasini olish
      directory = Directory('/storage/emulated/0/Download');
      // Agar bu yo'l xato bersa, alternativ:
      if (!await directory.exists()) {
        directory = await getExternalStorageDirectory();
      }
    } else {
      directory = await getApplicationDocumentsDirectory();
    }

    final String filePath = "${directory!.path}/$fileName";
    final File file = File(filePath);

    // 2. Faylni yozish
    await file.writeAsBytes(bytes);

    // 3. Foydalanuvchiga xabar berish
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Fayl saqlandi: $filePath")),
    );

    // Xohlasangiz ulashish oynasini ham qoldirishingiz mumkin
    await Share.shareXFiles([XFile(file.path)], text: 'Fayl tayyor!');
  }
  // --- CSV EKSPORT ---
  Future<void> _exportCSV() async {
    if (students.isEmpty) return;
    List<List<dynamic>> rows = [["ID", "Ism", "Ball"]];
    for (var s in students) {
      rows.add([s.id, s.name, s.score]);
    }
    String csvData = const ListToCsvConverter().convert(rows);
    await _saveAndShare("talabalar_list.csv", csvData.codeUnits);
  }

  // --- PDF EKSPORT ---
  Future<void> _exportPDF() async {
    if (students.isEmpty) return;
    final pdf = pw.Document();
    pdf.addPage(pw.Page(build: (pw.Context context) {
      return pw.Table.fromTextArray(
          data: [["ID", "Ism", "Ball"], ...students.map((e) => [e.id, e.name, e.score])]
      );
    }));
    await _saveAndShare("talabalar_list.pdf", await pdf.save());
  }

  // --- DOC EKSPORT (Word o'qiydigan formatda) ---
  Future<void> _exportDOC() async {
    if (students.isEmpty) return;
    // Oddiy matn ko'rinishida jadval yasaymiz
    String docContent = "TALABALAR RO'YXATI\n\n";
    docContent += "ID\tIsm Familiya\tBall\n";
    docContent += "---------------------------------\n";
    for (var s in students) {
      docContent += "${s.id}\t${s.name}\t${s.score}\n";
    }
    // .doc kengaytmasi bilan saqlaymiz
    await _saveAndShare("talabalar_list.doc", docContent.codeUnits);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("SQLite Manager"),
        actions: [
          IconButton(onPressed: _exportCSV, icon: const Icon(Icons.table_view)),
          IconButton(onPressed: _exportPDF, icon: const Icon(Icons.picture_as_pdf)),
          IconButton(onPressed: _exportDOC, icon: const Icon(Icons.document_scanner)),
        ],
      ),
      body: ListView.builder(
        itemCount: students.length,
        itemBuilder: (ctx, i) {
          final s = students[i];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: ListTile(
              title: Text(s.name),
              subtitle: Text("Ball: ${s.score}"),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _showForm(s)),
                  IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () async {
                    await DatabaseHelper.instance.delete(s.id!);
                    _refreshData();
                  }),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showForm(null),
        child: const Icon(Icons.add),
      ),
    );
  }
}