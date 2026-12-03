import 'package:supabase_flutter/supabase_flutter.dart';

const _monthsId = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String formatRelativeTime(DateTime? dateTime) {
  if (dateTime == null) return 'Baru saja';

  final local = dateTime.toLocal();
  final now = DateTime.now();
  final diff = now.difference(local);

  if (diff.isNegative || diff.inMinutes < 1) {
    return 'Baru saja';
  }
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes} menit lalu';
  }
  if (diff.inHours < 24) {
    return '${diff.inHours} jam lalu';
  }
  if (diff.inDays == 1) {
    return 'Kemarin';
  }
  if (diff.inDays < 7) {
    return '${diff.inDays} hari lalu';
  }
  return '${local.day} ${_monthsId[local.month - 1]} ${local.year}';
}

String formatItemStatusLabel(String status) {
  switch (status.toLowerCase()) {
    case 'selesai':
      return 'Selesai';
    case 'dibatalkan':
      return 'Dibatalkan';
    case 'aktif':
    default:
      return 'Aktif';
  }
}

String formatErrorMessage(Object error) {
  final raw = error is AuthException
      ? error.message
      : error.toString().replaceFirst('Exception: ', '');
  final lower = raw.toLowerCase();

  if (lower.contains('invalid login credentials')) {
    return 'Email atau kata sandi salah. Silakan periksa kembali.';
  }
  if (lower.contains('email not confirmed')) {
    return 'Email belum diverifikasi. Silakan cek kotak masuk email kamu.';
  }
  if (lower.contains('user already registered') ||
      lower.contains('already been registered')) {
    return 'Email ini sudah terdaftar. Silakan masuk dengan akunmu.';
  }
  if (lower.contains('password should be at least')) {
    return 'Kata sandi minimal harus terdiri dari 6 karakter.';
  }
  if (lower.contains('rate limit') || lower.contains('too many requests')) {
    return 'Terlalu banyak percobaan. Tunggu beberapa saat lalu coba lagi.';
  }
  if (lower.contains('socketexception') ||
      lower.contains('failed host lookup') ||
      lower.contains('clientexception') ||
      lower.contains('network')) {
    return 'Koneksi internet bermasalah. Periksa jaringanmu lalu coba lagi.';
  }
  if (lower.contains('invalid email') || lower.contains('unable to validate email')) {
    return 'Format email tidak valid.';
  }
  if (lower.contains('new password should be different')) {
    return 'Kata sandi baru harus berbeda dari kata sandi sebelumnya.';
  }
  if (lower.contains('delete_user_account') &&
      (lower.contains('could not find') || lower.contains('does not exist'))) {
    return 'Fungsi penghapusan akun belum aktif di server Supabase. Pastikan supabase_schema.sql terbaru sudah dijalankan.';
  }
  if ((lower.contains('content_reports') || lower.contains('blocked_users')) &&
      (lower.contains('could not find') || lower.contains('does not exist'))) {
    return 'Fitur moderasi belum aktif di server Supabase. Pastikan supabase_schema.sql terbaru sudah dijalankan.';
  }
  return raw;
}
