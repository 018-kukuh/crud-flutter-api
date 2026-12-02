import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const MyApp());

// ====================== MODEL ======================
class Catatan {
  int id;
  String title;
  String body;
  bool isLocal; // true = dibuat dari aplikasi (API palsu tidak menyimpan permanen)

  Catatan({
    required this.id,
    required this.title,
    required this.body,
    this.isLocal = false,
  });

  factory Catatan.fromJson(Map<String, dynamic> json) => Catatan(
        id: json['id'] ?? 0,
        title: json['title'] ?? '',
        body: json['body'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'body': body,
        'userId': 1,
      };
}

// ====================== API SERVICE ======================
class ApiService {
  static const String baseUrl = 'https://jsonplaceholder.typicode.com/posts';
  static const Map<String, String> headers = {
    'Content-Type': 'application/json; charset=UTF-8',
  };

  // READ
  Future<List<Catatan>> getAll() async {
    final res = await http.get(Uri.parse('$baseUrl?_limit=20'));
    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);
      return data.map((e) => Catatan.fromJson(e)).toList();
    }
    throw Exception('Gagal memuat data (${res.statusCode})');
  }

  // CREATE
  Future<void> create(Catatan c) async {
    final res = await http.post(
      Uri.parse(baseUrl),
      headers: headers,
      body: jsonEncode(c.toJson()),
    );
    if (res.statusCode != 201) {
      throw Exception('Gagal menambah data (${res.statusCode})');
    }
  }

  // UPDATE
  Future<void> update(Catatan c) async {
    final res = await http.put(
      Uri.parse('$baseUrl/${c.id}'),
      headers: headers,
      body: jsonEncode(c.toJson()),
    );
    if (res.statusCode != 200) {
      throw Exception('Gagal mengubah data (${res.statusCode})');
    }
  }

  // DELETE
  Future<void> delete(int id) async {
    final res = await http.delete(Uri.parse('$baseUrl/$id'));
    if (res.statusCode != 200) {
      throw Exception('Gagal menghapus data (${res.statusCode})');
    }
  }
}

// ====================== APP ======================
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CRUD Catatan API',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const CatatanPage(),
    );
  }
}

class CatatanPage extends StatefulWidget {
  const CatatanPage({super.key});

  @override
  State<CatatanPage> createState() => _CatatanPageState();
}

class _CatatanPageState extends State<CatatanPage> {
  final ApiService _api = ApiService();
  List<Catatan> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  // READ
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getAll();
      if (!mounted) return;
      setState(() => _items = data);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // CREATE + UPDATE (satu form untuk keduanya)
  Future<void> _showForm({Catatan? item}) async {
    final formKey = GlobalKey<FormState>();
    final titleC = TextEditingController(text: item?.title ?? '');
    final bodyC = TextEditingController(text: item?.body ?? '');
    final isEdit = item != null;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit ? 'Ubah Catatan' : 'Tambah Catatan'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: titleC,
                  decoration: const InputDecoration(labelText: 'Judul'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Judul wajib diisi' : null,
                ),
                TextFormField(
                  controller: bodyC,
                  decoration: const InputDecoration(labelText: 'Isi'),
                  maxLines: 3,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Isi wajib diisi' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (saved != true) return;

    try {
      if (isEdit) {
        final updated = Catatan(
          id: item.id,
          title: titleC.text.trim(),
          body: bodyC.text.trim(),
          isLocal: item.isLocal,
        );
        // Data lokal (id > 100) tidak ada di server API palsu, jadi cukup ubah lokal
        if (!updated.isLocal) await _api.update(updated);
        if (!mounted) return;
        setState(() {
          final i = _items.indexWhere((e) => e.id == item.id);
          if (i != -1) _items[i] = updated;
        });
        _snack('Catatan berhasil diubah');
      } else {
        final baru = Catatan(
          id: DateTime.now().millisecondsSinceEpoch,
          title: titleC.text.trim(),
          body: bodyC.text.trim(),
          isLocal: true,
        );
        await _api.create(baru);
        if (!mounted) return;
        setState(() => _items.insert(0, baru));
        _snack('Catatan berhasil ditambahkan');
      }
    } catch (e) {
      _snack(e.toString());
    }
  }

  // DELETE
  Future<void> _delete(Catatan item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: Text('"${item.title}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      if (!item.isLocal) await _api.delete(item.id);
      if (!mounted) return;
      setState(() => _items.removeWhere((e) => e.id == item.id));
      _snack('Catatan berhasil dihapus');
    } catch (e) {
      _snack(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CRUD Catatan (API)'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty) {
      return const Center(child: Text('Belum ada catatan'));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 90),
        itemCount: _items.length,
        itemBuilder: (context, i) {
          final item = _items[i];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ListTile(
              title: Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                item.body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Ubah',
                    icon: const Icon(Icons.edit),
                    onPressed: () => _showForm(item: item),
                  ),
                  IconButton(
                    tooltip: 'Hapus',
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _delete(item),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
