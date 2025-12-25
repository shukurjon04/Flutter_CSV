// --- 1. MA'LUMOTLAR MODELI ---
class Student {
  final int? id;
  final String name;
  final int score;

  Student({this.id, required this.name, required this.score});

  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name, 'score': score};
  }
}