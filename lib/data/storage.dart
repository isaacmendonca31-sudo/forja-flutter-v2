/// Armazenamento de registros {tipo, id, json}, como no PWA.
abstract class Storage {
  Future<List<({String kind, String id, String data})>> readAll();
  Future<void> put(String kind, String id, String data);
  Future<void> remove(String kind, String id);
}

/// Usado nos testes.
class MemoryStorage implements Storage {
  final Map<(String, String), String> records = {};

  @override
  Future<List<({String kind, String id, String data})>> readAll() async => [
        for (final e in records.entries)
          (kind: e.key.$1, id: e.key.$2, data: e.value),
      ];

  @override
  Future<void> put(String kind, String id, String data) async {
    records[(kind, id)] = data;
  }

  @override
  Future<void> remove(String kind, String id) async {
    records.remove((kind, id));
  }
}
