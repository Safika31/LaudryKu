import 'package:supabase_flutter/supabase_flutter.dart';

class ApiService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  static num _angka(dynamic nilai) {
    if (nilai is num) return nilai;
    return num.tryParse(nilai?.toString() ?? '') ?? 0;
  }

  static Map<String, dynamic> _formatData(
      Map<String, dynamic> data,
      ) {
    return {
      'kode_pesanan': data['kode_pesanan'],
      'nama_pelanggan':
      (data['nama'] ?? data['nama_pelanggan'] ?? '').toString(),
      'no_hp': (data['hp'] ?? data['no_hp'] ?? '').toString(),
      'alamat': (data['alamat'] ?? '').toString(),
      'jenis_layanan':
      (data['layanan'] ?? data['jenis_layanan'] ?? 'Cuci Kering')
          .toString(),
      'jenis_paket':
      (data['paket'] ?? data['jenis_paket'] ?? 'Reguler').toString(),
      'berat': _angka(data['berat']),
      'harga_per_kg': _angka(data['harga'] ?? data['harga_per_kg']),
      'total_harga': _angka(data['total'] ?? data['total_harga']),
      'catatan': (data['catatan'] ?? '').toString(),
      'status': (data['status'] ?? 'Menunggu').toString(),
    };
  }

  static Map<String, dynamic> _formatHasil(
      Map<String, dynamic> data,
      ) {
    return {
      'id': data['id'],
      'kode_pesanan': data['kode_pesanan'],
      'tanggal': data['tanggal_masuk'],
      'nama': data['nama_pelanggan'] ?? '',
      'hp': data['no_hp'] ?? '',
      'alamat': data['alamat'] ?? '',
      'layanan': data['jenis_layanan'] ?? 'Cuci Kering',
      'paket': data['jenis_paket'] ?? 'Reguler',
      'berat': data['berat'] ?? 0,
      'harga': data['harga_per_kg'] ?? 0,
      'total': data['total_harga'] ?? 0,
      'catatan': data['catatan'] ?? '',
      'status': data['status'] ?? 'Menunggu',
      'tanggal_selesai': data['tanggal_selesai'],
    };
  }

  // Mengambil semua pesanan
  static Future<List<dynamic>> getPesanan() async {
    final hasil = await _supabase
        .from('pesanan')
        .select()
        .order('tanggal_masuk', ascending: false);

    return hasil.map((data) => _formatHasil(data)).toList();
  }

  // Menambahkan pesanan
  static Future<Map<String, dynamic>> tambahPesanan(
      Map<String, dynamic> data,
      ) async {
    final hasil = await _supabase
        .from('pesanan')
        .insert(_formatData(data))
        .select()
        .single();

    return {
      'success': true,
      'message': 'Pesanan berhasil ditambahkan',
      'data': _formatHasil(hasil),
    };
  }

  // Mengedit pesanan
  static Future<Map<String, dynamic>> editPesanan(
      Map<String, dynamic> data,
      ) async {
    final id = data['id'];

    if (id == null) {
      throw Exception('ID pesanan tidak ditemukan');
    }

    final hasil = await _supabase
        .from('pesanan')
        .update(_formatData(data))
        .eq('id', id)
        .select()
        .single();

    return {
      'success': true,
      'message': 'Pesanan berhasil diperbarui',
      'data': _formatHasil(hasil),
    };
  }

  // Menghapus pesanan
  static Future<Map<String, dynamic>> hapusPesanan(int id) async {
    await _supabase
        .from('pesanan')
        .delete()
        .eq('id', id);

    return {
      'success': true,
      'message': 'Pesanan berhasil dihapus',
    };
  }

  // Mengambil notifikasi berdasarkan nomor HP
  static Future<List<dynamic>> getNotifikasi(String hp) async {
    final hasil = await _supabase
        .from('pesanan')
        .select()
        .eq('no_hp', hp)
        .order('tanggal_masuk', ascending: false);

    return hasil.map((data) => _formatHasil(data)).toList();
  }

  // Mengambil notifikasi pesanan yang sudah selesai
  static Future<List<dynamic>> getNotifikasiBaru(String hp) async {
    final hasil = await _supabase
        .from('pesanan')
        .select()
        .eq('no_hp', hp)
        .eq('status', 'Selesai')
        .order('tanggal_masuk', ascending: false);

    return hasil.map((data) => _formatHasil(data)).toList();
  }
}
