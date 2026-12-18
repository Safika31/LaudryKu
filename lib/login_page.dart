
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'pelanggan_page.dart';

class LoginPage extends StatefulWidget {
  final VoidCallback onLoginSuccess;

  const LoginPage({
    super.key,
    required this.onLoginSuccess,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final hpController = TextEditingController();

  bool modeAdmin = true;
  bool passwordVisible = false;
  bool memuat = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    hpController.dispose();
    super.dispose();
  }

  void pesan(String isi) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isi)),
    );
  }

  Future<void> masukAdmin() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      pesan('Email dan password harus diisi.');
      return;
    }

    setState(() => memuat = true);

    try {
      final hasil = await Supabase.instance.client.auth
          .signInWithPassword(
        email: email,
        password: password,
      );

      final user = hasil.user;

      if (user == null) {
        throw Exception('Akun tidak ditemukan.');
      }

      final profil = await Supabase.instance.client
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .single();

      if (profil['role'] != 'admin') {
        await Supabase.instance.client.auth.signOut();
        throw Exception('Akun ini bukan akun admin.');
      }

      if (!mounted) return;

      widget.onLoginSuccess();
    } catch (e) {
      if (!mounted) return;

      pesan('Login gagal. Periksa email dan password.');
    } finally {
      if (mounted) {
        setState(() => memuat = false);
      }
    }
  }

  void masukPelanggan() {
    final hp = hpController.text.trim();

    if (hp.isEmpty) {
      pesan('Masukkan nomor HP terlebih dahulu.');
      return;
    }

    final nomorBersih = hp.replaceAll(RegExp(r'[^0-9]'), '');

    if (nomorBersih.isEmpty) {
      pesan('Nomor HP harus berupa angka.');
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PelangganPage(hp: hp),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FF),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.local_laundry_service_rounded,
                  size: 65,
                  color: Color(0xFF5B8DEF),
                ),
                const SizedBox(height: 12),
                const Text(
                  'LaundryKu',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF243451),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Silakan masuk untuk melanjutkan',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.blueGrey),
                ),
                const SizedBox(height: 28),

                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(
                          child: Text('Admin'),
                        ),
                        selected: modeAdmin,
                        onSelected: (_) {
                          setState(() => modeAdmin = true);
                        },
                        selectedColor: const Color(0xFFDCE7FF),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(
                          child: Text('Pelanggan'),
                        ),
                        selected: !modeAdmin,
                        onSelected: (_) {
                          setState(() => modeAdmin = false);
                        },
                        selectedColor: const Color(0xFFDCE7FF),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                if (modeAdmin) ...[
                  const Text(
                    'Email Admin',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      hintText: 'Masukkan email admin',
                      prefixIcon: const Icon(Icons.email_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Password',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: passwordController,
                    obscureText: !passwordVisible,
                    decoration: InputDecoration(
                      hintText: 'Masukkan password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          passwordVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() {
                            passwordVisible = !passwordVisible;
                          });
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ] else ...[
                  const Text(
                    'Nomor HP',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: hpController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: 'Masukkan nomor HP terdaftar',
                      prefixIcon: const Icon(Icons.phone_android),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Masukkan nomor HP yang digunakan saat '
                        'mendaftarkan pesanan laundry.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blueGrey,
                    ),
                  ),
                ],

                const SizedBox(height: 26),

                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: memuat
                        ? null
                        : (modeAdmin
                        ? masukAdmin
                        : masukPelanggan),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B8DEF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: memuat
                        ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                        : Text(
                      modeAdmin
                          ? 'Login Admin'
                          : 'Lihat Pesanan',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
