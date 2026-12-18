
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'api_service.dart';
import 'notification_service.dart';

class PelangganPage extends StatefulWidget {
  final String hp;

  const PelangganPage({super.key, required this.hp});

  @override
  State<PelangganPage> createState() => _PelangganPageState();
}

class _PelangganPageState extends State<PelangganPage> {
  static const biru = Color(0xFF5B8DEF);
  static const teksGelap = Color(0xFF243451);
  static const garisAbu = Color(0xFFDDE5F5);

  List<Map<String, dynamic>> pesanan = [];
  bool memuat = true;
  final Set<String> sudahDinotif = {};
  Timer? timer;
  String filter = 'Semua';

  String angka(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

  String get _kunciNotif => 'notif_selesai_${angka(widget.hp)}';

  @override
  void initState() {
    super.initState();
    mulai();
  }

  Future<void> mulai() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      sudahDinotif.addAll(prefs.getStringList(_kunciNotif) ?? []);
    } catch (_) {}

    if (!mounted) return;

    await cek();

    if (!mounted) return;

    timer = Timer.periodic(
      const Duration(seconds: 5),
          (_) => cek(),
    );
  }

  Future<void> _simpanDinotif() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _kunciNotif,
        sudahDinotif.toList(),
      );
    } catch (_) {}
  }

  // LOGOUT PELANGGAN
  void _keluar() {
    timer?.cancel();

    Navigator.of(context).pushNamedAndRemoveUntil(
      '/login',
          (route) => false,
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  // CEK PESANAN
  Future<void> cek() async {
    try {
      final data = await ApiService.getPesanan();

      final milikku = data
          .map((e) => Map<String, dynamic>.from(e))
          .where((d) => angka('${d['hp']}') == angka(widget.hp))
          .toList();

      var adaBaru = false;

      for (final d in milikku) {
        final id = '${d['id']}';

        if (d['status'] == 'Selesai' &&
            !sudahDinotif.contains(id)) {
          sudahDinotif.add(id);
          adaBaru = true;

          await NotificationService.tampil(
            int.tryParse(id) ?? id.hashCode,
            'Laundry kamu sudah selesai! 🎉',
            'Pesanan atas nama ${d['nama']} siap diambil.',
          );
        }
      }

      if (adaBaru) await _simpanDinotif();

      if (!mounted) return;

      setState(() {
        pesanan = milikku;
        memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => memuat = false);
    }
  }

  // FORMAT RUPIAH
  String rupiah(dynamic v) {
    final n = (num.tryParse('$v') ?? 0).round();

    final s = n.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
    );

    return 'Rp$s';
  }

  // FORMAT TANGGAL
  String tanggal(dynamic v) {
    final d = DateTime.tryParse('$v');

    if (d == null) return '-';

    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  // IKON LAYANAN
  IconData ikonLayanan(String layanan) {
    switch (layanan) {
      case 'Cuci Kering Setrika':
        return Icons.dry_cleaning_rounded;
      case 'Lipat Saja':
        return Icons.checkroom_rounded;
      case 'Setrika Saja':
        return Icons.iron_rounded;
      default:
        return Icons.local_laundry_service_rounded;
    }
  }

  String get namaPelanggan {
    for (final d in pesanan) {
      final n = '${d['nama'] ?? ''}'.trim();
      if (n.isNotEmpty) return n;
    }

    return 'Pelanggan';
  }

  List<Map<String, dynamic>> get daftarSelesai =>
      pesanan.where((d) => d['status'] == 'Selesai').toList();

  List<Map<String, dynamic>> get pesananTampil {
    if (filter == 'Selesai') return daftarSelesai;

    if (filter == 'Diproses') {
      return pesanan.where((d) => d['status'] != 'Selesai').toList();
    }

    return pesanan;
  }

  // NOTIFIKASI
  void bukaNotifikasi() {
    final selesai = daftarSelesai;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Notifikasi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: teksGelap,
              ),
            ),
            const SizedBox(height: 12),
            if (selesai.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text('Belum ada notifikasi'),
                ),
              )
            else
              for (final d in selesai)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFDDF7EB),
                    child: Icon(
                      Icons.check_rounded,
                      color: Color(0xFF28A879),
                    ),
                  ),
                  title: const Text(
                    'Laundry kamu sudah selesai! 🎉',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${d['layanan']} • ${d['berat']} kg siap diambil.',
                  ),
                ),
          ],
        ),
      ),
    );
  }

  // PROGRES PESANAN
  Widget _progres(String status) {
    final aktif = status == 'Selesai'
        ? 2
        : (status == 'Diproses' ? 1 : 0);

    const label = ['Diterima', 'Diproses', 'Selesai'];

    return Column(
      children: [
        Row(
          children: List.generate(5, (i) {
            if (i.isOdd) {
              final sudah = (i ~/ 2) < aktif;

              return Expanded(
                child: Container(
                  height: 3,
                  color: sudah ? biru : garisAbu,
                ),
              );
            }

            final sudah = (i ~/ 2) <= aktif;

            return Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: sudah ? biru : garisAbu,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_rounded,
                size: 14,
                color: sudah ? Colors.white : Colors.white70,
              ),
            );
          }),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final t in label)
              Text(
                t,
                style: const TextStyle(
                  fontSize: 10,
                  color: Colors.blueGrey,
                ),
              ),
          ],
        ),
      ],
    );
  }

  // FILTER
  Widget _chipFilter(String nama) {
    final dipilih = filter == nama;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(nama),
        selected: dipilih,
        onSelected: (_) => setState(() => filter = nama),
        selectedColor: biru,
        backgroundColor: Colors.white,
        labelStyle: TextStyle(
          color: dipilih ? Colors.white : teksGelap,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        side: const BorderSide(color: garisAbu),
        showCheckmark: false,
      ),
    );
  }

  // KARTU PESANAN
  Widget _kartuPesanan(Map<String, dynamic> d) {
    final selesai = d['status'] == 'Selesai';
    final status = '${d['status']}';

    final teksStatus = selesai
        ? 'Selesai, siap diambil'
        : (status == 'Diproses' ? 'Sedang diproses' : 'Menunggu');

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8EDF7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF0FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  ikonLayanan('${d['layanan']}'),
                  color: biru,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${d['layanan']} • ${d['paket']}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: teksGelap,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${tanggal(d['tanggal'])}  •  ${d['berat']} kg',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.blueGrey,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: selesai
                      ? const Color(0xFFE2F7E9)
                      : const Color(0xFFFFF0D6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  teksStatus,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selesai
                        ? const Color(0xFF28A879)
                        : const Color(0xFFB9770E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _progres(status),
          const Divider(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  color: Colors.blueGrey,
                  fontSize: 13,
                ),
              ),
              Text(
                rupiah(d['total']),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: biru,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // TAMPILAN KOSONG
  Widget _kosong() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 50,
        horizontal: 24,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFFE7EEFF),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_laundry_service_outlined,
              size: 46,
              color: biru,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            pesanan.isEmpty
                ? 'Belum ada pesanan untuk nomor ini'
                : 'Tidak ada pesanan di kategori ini',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: teksGelap,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tarik layar ke bawah untuk memuat ulang.',
            style: TextStyle(
              color: Colors.blueGrey,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // TAMPILAN UTAMA
  @override
  Widget build(BuildContext context) {
    final aktif =
        pesanan.where((d) => d['status'] != 'Selesai').length;

    final selesai = daftarSelesai;
    final tampil = pesananTampil;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FF),
      appBar: AppBar(
        title: const Text(
          'LaundryKu',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: biru,
        foregroundColor: Colors.white,
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Notifikasi',
                icon: const Icon(Icons.notifications_none_rounded),
                onPressed: bukaNotifikasi,
              ),
              if (selesai.isNotEmpty)
                Positioned(
                  right: 12,
                  top: 12,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: _keluar,
          ),
        ],
      ),
      body: memuat
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: cek,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            Text(
              'Halo, $namaPelanggan! 👋',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: teksGelap,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              pesanan.isEmpty
                  ? 'Belum ada pesanan.'
                  : '$aktif pesanan aktif • ${selesai.length} siap diambil',
              style: const TextStyle(
                color: Colors.blueGrey,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),

            if (selesai.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF34C38F),
                      Color(0xFF28A879),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.celebration_rounded,
                      color: Colors.white,
                      size: 34,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Laundry kamu sudah siap diambil! 🎉',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${selesai.length} pesanan selesai. '
                                'Silakan datang ke LaundryKu.',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _chipFilter('Semua'),
                  _chipFilter('Diproses'),
                  _chipFilter('Selesai'),
                ],
              ),
            ),
            const SizedBox(height: 14),

            if (tampil.isEmpty)
              _kosong()
            else
              for (final d in tampil) _kartuPesanan(d),
          ],
        ),
      ),
    );
  }
}
