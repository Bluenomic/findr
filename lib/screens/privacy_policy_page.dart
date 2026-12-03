import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/sample_data.dart';
import '../widgets/app_widgets.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  static const String developerEmail = 'muffid515@gmail.com';
  static const String webPrivacyUrl =
      'https://bluenomic.github.io/findr/privacy-policy.html';

  Future<void> _openExternalUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka tautan eksternal.')),
        );
      }
    }
  }

  Widget _buildSection(String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.55,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        title: const Text(
          'Kebijakan Privasi',
          style: TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.ink,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppHeading(
                title: 'Privasi & Komunitas',
                subtitle: 'Berlaku efektif mulai Desember 2026 · Findr',
              ),
              const SizedBox(height: 18),
              _buildSection(
                '1. Data yang Kami Kumpulkan',
                'Untuk menjalankan layanan laporan barang hilang dan ditemukan, Findr mengumpulkan data yang kamu berikan secara sadar:\n'
                    '• Informasi akun: nama lengkap, alamat email, dan nomor HP (opsional untuk koordinasi WhatsApp/telepon).\n'
                    '• Konten laporan: judul, kategori, kabupaten/kota, deskripsi lokasi teks, keterangan barang, serta foto barang yang kamu unggah.\n'
                    '• Data klaim & moderasi: bukti kepemilikan yang dikirim ke pelapor, laporan penyalahgunaan konten, serta daftar pengguna yang kamu blokir.',
              ),
              _buildSection(
                '2. Tujuan Penggunaan & Penyimpanan Data',
                'Data digunakan semata-mata untuk menampilkan laporan barang hilang/ditemukan, memfasilitasi proses verifikasi klaim kepemilikan, serta menjaga keamanan komunitas.\n\n'
                    'Autentikasi, basis data, dan penyimpanan foto barang dikelola menggunakan layanan cloud Supabase dengan enkripsi transmisi HTTPS. Kami tidak menjual data pribadimu kepada pihak ketiga.',
              ),
              _buildSection(
                '3. Pedoman Konten Pengguna (UGC)',
                'Pengguna dilarang mengunggah konten yang melanggar hukum, mengandung kekerasan, SARA, penipuan, spam, atau mengekspos data sensitif orang lain secara terbuka (seperti nomor NIK KTP, SIM, atau nomor kartu perbankan — pastikan bagian sensitif disamarkan sebelum difoto).\n\n'
                    'Kamu dapat menggunakan menu titik tiga (⋮) di halaman Detail Barang untuk melaporkan postingan bermasalah atau memblokir pengguna lain. Postingan yang dilaporkan atau milik pengguna yang diblokir akan langsung disembunyikan dari Beranda.',
              ),
              _buildSection(
                '4. Hak Akses & Penghapusan Akun Permanen',
                'Kamu dapat memperbarui nama dan nomor HP kapan saja melalui tab Akun → Edit profil.\n\n'
                    'Kamu juga berhak menghapus akun secara permanen langsung dari aplikasi melalui tab Akun → Hapus akun. Penghapusan akun akan menghapus data akun, profil, seluruh laporan barang, klaim, serta data moderasi terkait secara permanen dari sistem kami.',
              ),
              _buildSection(
                '5. Kontak Pengembang',
                'Jika ada pertanyaan mengenai privasi, laporan pelanggaran konten, atau permintaan penghapusan akun setelah aplikasi dicopot, hubungi kami melalui email:\n$developerEmail',
              ),
              const SizedBox(height: 6),
              AppOutlinedButton(
                label: 'Hubungi via Email',
                onPressed: () =>
                    _openExternalUrl(context, 'mailto:$developerEmail?subject=Findr%20Privasi%20%26%20Bantuan'),
              ),
              const SizedBox(height: 10),
              Center(
                child: TextButton(
                  onPressed: () => _openExternalUrl(context, webPrivacyUrl),
                  child: const Text(
                    'Buka versi web Kebijakan Privasi',
                    style: TextStyle(
                      color: AppColors.green,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
