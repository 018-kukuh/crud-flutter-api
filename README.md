# CRUD Flutter API

Aplikasi Flutter sederhana untuk mengelola data **Catatan** (CRUD) yang terintegrasi dengan REST API.

Dibuat untuk tugas praktikum Pemrograman Berbasis Platform (asynchronous).

## Fitur

- **Create**: menambah catatan baru lewat form
- **Read**: menampilkan daftar catatan dari API
- **Update**: mengubah judul dan isi catatan
- **Delete**: menghapus catatan dengan konfirmasi
- Validasi form, loading indicator, penanganan error, dan pull-to-refresh

## API yang Digunakan

[JSONPlaceholder](https://jsonplaceholder.typicode.com) (resource `/posts`), API palsu untuk latihan.

| Operasi | Method | Endpoint |
|---------|--------|----------|
| Read    | GET    | `/posts?_limit=20` |
| Create  | POST   | `/posts` |
| Update  | PUT    | `/posts/{id}` |
| Delete  | DELETE | `/posts/{id}` |

> Catatan: JSONPlaceholder tidak menyimpan perubahan secara permanen. Server membalas sukses, lalu aplikasi memperbarui tampilan secara lokal. Data yang dibuat dari aplikasi hanya diubah/dihapus secara lokal.

## Cara Menjalankan

```bash
flutter pub get
flutter run
```

## Struktur

```
lib/
  main.dart   # model, service API, dan UI
```

## Teknologi

- Flutter (Material 3)
- Package `http`
