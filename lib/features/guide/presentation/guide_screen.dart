import 'package:flutter/material.dart';

const _sections = {
  '1. Buka periode':
      'Di tab Periode, tekan Buka Periode Pertama lalu pilih bulannya. Hanya '
      'satu periode yang bisa terbuka pada satu waktu.',
  '2. Isi stok awal':
      'Di tab Input, pilih jenis Opening Stock untuk tiap barang yang sudah '
      'ada di gudang. Tanggalnya selalu awal periode. Pilihan ini hanya '
      'muncul di periode pertama.',
  '3. Catat mutasi':
      'Di tab Input, pilih barang, pilih Masuk atau Keluar, isi jumlah dan '
      'tanggalnya, lalu Simpan. Keluar yang melebihi stok ditolak.',
  'Barang baru':
      'Pilih Barang baru di tab Input, isi nama, kategori (Green Bean atau '
      'Roasted Bean), dan varietas. Kode GB atau RB dibuat otomatis.',
  'Mengisi jumlah':
      'Semua jumlah dalam kg. Desimal memakai koma; titik yang Anda ketik '
      'otomatis menjadi koma. Jadi 250 gram ditulis 0,25, dan seribu dua '
      'ratus lima puluh ditulis 1250 tanpa titik.',
  'Melihat stok':
      'Beranda menampilkan total dan saldo tiap barang pada periode yang '
      'terbuka. Tap satu barang untuk membuka Kartu Stok: riwayat mutasi '
      'beserta saldo berjalannya.',
  'Stock opname':
      'Bila hasil timbang berbeda dengan saldo, catat selisihnya sebagai '
      'Masuk atau Keluar dan tulis alasannya di Catatan.',
  'Cari, ubah, atau hapus':
      'Di tab Mutasi, cari atau saring menurut periode, barang, dan jenis, '
      'atau ubah urutannya. Tap mutasi untuk mengubah atau menghapus. Mutasi '
      'bergembok tidak bisa diubah: periodenya sudah ditutup, atau saldo awal '
      'hasil carry-over.',
  '4. Tutup buku':
      'Di akhir bulan, tekan Tutup Buku di tab Periode dan periksa saldonya. '
      'Setelah ditutup tidak bisa dibuka lagi. Saat membuka periode '
      'berikutnya, saldo akhir otomatis menjadi stok awal.',
  'Laporan dan export':
      'Tab Laporan merangkum stok awal, masuk, keluar, dan saldo akhir. '
      'Tombol Export Excel ada di Laporan dan Mutasi; pilih Simpan ke HP atau '
      'Bagikan. Export dari Mutasi mengikuti saringan yang sedang tampil.',
  'Tampilan':
      'Ikon tema di kanan atas Beranda memilih Sistem, Terang, atau Gelap.',
  'Backup dan pulihkan':
      'Data hanya ada di HP ini. Buat backup dari Pengaturan setidaknya '
      'seminggu sekali, lalu simpan juga di luar HP, misalnya Google Drive. '
      'Pulihkan dari backup menimpa semua data dengan isi file yang dipilih.',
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
