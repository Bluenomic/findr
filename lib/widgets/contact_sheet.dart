import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/supabase_config.dart';
import '../models/sample_data.dart';
import '../services/supabase_service.dart';

String _cleanPhoneNumber(String raw) {
  var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return '';
  if (digits.startsWith('0')) {
    digits = '62${digits.substring(1)}';
  } else if (!digits.startsWith('62')) {
    digits = '62$digits';
  }
  return digits;
}

Future<void> _openWhatsApp(
  BuildContext context,
  String phone,
  String messageText,
) async {
  final clean = _cleanPhoneNumber(phone);
  if (clean.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nomor telepon tidak valid.')),
    );
    return;
  }
  final text = Uri.encodeComponent(messageText);
  final uri = Uri.parse('https://wa.me/$clean?text=$text');
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    }
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: phone));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Tidak dapat membuka WhatsApp. Nomor $phone telah disalin ke clipboard.',
          ),
        ),
      );
    }
  }
}

Future<void> _callPhone(BuildContext context, String phone) async {
  final clean = _cleanPhoneNumber(phone);
  final uri = Uri.parse('tel:$clean');
  try {
    await launchUrl(uri);
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: phone));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Nomor $phone telah disalin ke clipboard.')),
      );
    }
  }
}

Future<void> _copyPhone(BuildContext context, String phone) async {
  await Clipboard.setData(ClipboardData(text: phone));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Nomor telepon berhasil disalin ke clipboard!'),
      ),
    );
  }
}

Future<void> showContactBottomSheet({
  required BuildContext context,
  required String contactName,
  required String whatsappMessage,
  String title = 'Kontak',
  String? subtitle,
  String? phone,
  String? userId,
}) async {
  String? resolvedPhone = phone;

  if ((resolvedPhone == null || resolvedPhone.trim().isEmpty) &&
      userId != null &&
      userId.isNotEmpty &&
      SupabaseConfig.isInitialized) {
    resolvedPhone = await SupabaseService.getUserPhone(userId);
  }

  if (!context.mounted) return;

  final displayName = contactName.trim().isNotEmpty ? contactName.trim() : 'Pengguna Findr';
  final hasPhone = resolvedPhone != null && resolvedPhone.trim().isNotEmpty;
  final displayPhone = hasPhone ? resolvedPhone.trim() : 'Nomor belum dicantumkan';

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD6DDD2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.lime,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.contact_phone_rounded,
                      color: AppColors.green,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle ?? 'Hubungi $displayName untuk koordinasi barang',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E7DE)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            displayPhone,
                            style: TextStyle(
                              fontSize: 14,
                              color: hasPhone ? AppColors.green : AppColors.muted,
                              fontWeight: hasPhone ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasPhone)
                      IconButton(
                        tooltip: 'Salin nomor',
                        icon: const Icon(Icons.copy_rounded, color: AppColors.green),
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _copyPhone(context, displayPhone);
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (hasPhone) ...[
                FilledButton.icon(
                  icon: const Icon(Icons.chat_rounded, color: Colors.white, size: 20),
                  label: const Text(
                    'Chat di WhatsApp',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _openWhatsApp(context, displayPhone, whatsappMessage);
                  },
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy_rounded, color: AppColors.ink, size: 18),
                  label: const Text(
                    'Salin Nomor Telepon',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFD6DDD2)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _copyPhone(context, displayPhone);
                  },
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.phone_rounded, color: AppColors.ink, size: 18),
                  label: const Text(
                    'Telepon Langsung',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFD6DDD2)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _callPhone(context, displayPhone);
                  },
                ),
              ] else ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Pengguna ini belum mendaftarkan nomor telepon pada akunnya.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
