import 'package:flutter/material.dart';

const _sections = {
  '1. Buka periode':
      'Di tab Periode, tekan Buka Periode Pertama lalu pilih bulannya. Hanya '
      'satu periode yang bisa terbuka pada satu waktu.',
  '2. Isi stok awal':
      'Di tab Input, pilih jenis Opening Stock untuk tiap barang yang sudah '
      'ada di gudang. Pilihan ini hanya muncul di periode pertama.',
  '3. Catat mutasi':
      'Di tab Input, pilih barang atau Barang baru, pilih Masuk atau Keluar, '
      'lalu isi jumlahnya dalam kg. Desimal memakai '
      'koma, contoh 12,5. Keluar yang melebihi stok ditolak.',
  'Stock opname':
      'Bila hasil timbang berbeda dengan saldo, catat selisihnya sebagai '
      'Masuk atau Keluar dan tulis alasannya di Catatan.',
  'Ubah atau hapus':
      'Di tab Mutasi, tap mutasi yang ingin diubah. Mutasi bergembok tidak '
      'bisa diubah: periodenya sudah ditutup, atau saldo awal hasil '
      'carry-over.',
  '4. Tutup buku':
      'Di akhir bulan, tekan Tutup Buku di tab Periode dan periksa saldonya. '
      'Setelah ditutup tidak bisa dibuka lagi. Saat membuka periode '
      'berikutnya, saldo akhir otomatis menjadi stok awal.',
  'Laporan dan export':
      'Tab Laporan merangkum stok awal, masuk, keluar, dan saldo akhir. '
      'Tombol Export Excel di Laporan dan Mutasi bisa menyimpan file ke HP '
      'atau membagikannya.',
  'Backup':
      'Data hanya ada di HP ini. Buat backup dari Pengaturan setidaknya '
      'seminggu sekali, lalu simpan di luar HP, misalnya Google Drive. Untuk '
      'memulihkan, pilih file backup tersebut.',
  'Reset semua data':
      'Di Pengaturan. Semua barang, mutasi, dan periode dihapus permanen. '
      'Hanya bisa dikembalikan dari file backup.',
};

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Panduan')),
      body: ListView(
        // Padding manual mematikan jarak aman otomatis, jadi ditambahkan lagi
        // agar akhir halaman tidak tertutup tombol navigasi HP.
        padding: const EdgeInsets.all(16)
            .add(EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom)),
        children: [
          for (final MapEntry(key: title, value: body) in _sections.entries)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    Text(body),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
