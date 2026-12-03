import 'package:flutter/material.dart';
import '../models/sample_data.dart';
import '../services/supabase_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_widgets.dart';
import 'login_page.dart';
import 'privacy_policy_page.dart';
import 'register_page.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  String? _profileName;
  String? _profilePhone;

  @override
  void initState() {
    super.initState();
    isSignedInNotifier.addListener(_onAuthChanged);
    _loadProfile();
  }

  @override
  void dispose() {
    isSignedInNotifier.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = SupabaseService.currentUser;
    if (user == null) {
      if (mounted) {
        setState(() {
          _profileName = null;
          _profilePhone = null;
        });
      }
      return;
    }

    final profile = await SupabaseService.fetchCurrentUserProfile();
    if (!mounted) return;
    setState(() {
      _profileName = (profile?['full_name'] as String?)?.trim();
      _profilePhone = (profile?['phone'] as String?)?.trim();
    });
  }

  Future<void> _openEditProfileSheet(String currentName, String currentPhone) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: currentName);
    final phoneCtrl = TextEditingController(
      text: currentPhone == 'Belum ditambahkan' ? '' : currentPhone,
    );
    bool isSaving = false;

    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                22,
                16,
                22,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SafeArea(
                top: false,
                child: Form(
                  key: formKey,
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
                      const SizedBox(height: 16),
                      const Text(
                        'Edit profil',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Nomor HP digunakan untuk koordinasi WhatsApp/Telepon saat serah-terima barang.',
                        style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                      ),
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: nameCtrl,
                        decoration: InputDecoration(
                          labelText: 'Nama lengkap',
                          filled: true,
                          fillColor: AppColors.cream,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFD6DDD2)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFD6DDD2)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.green,
                              width: 2,
                            ),
                          ),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Nama lengkap wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: 'Nomor HP / WhatsApp',
                          hintText: 'Contoh: 081234567890',
                          filled: true,
                          fillColor: AppColors.cream,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFD6DDD2)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFD6DDD2)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.green,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      AppPrimaryButton(
                        label: isSaving ? 'Menyimpan…' : 'Simpan perubahan',
                        onPressed: isSaving
                            ? () {}
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                setModalState(() => isSaving = true);
                                try {
                                  await SupabaseService.updateUserProfile(
                                    fullName: nameCtrl.text,
                                    phone: phoneCtrl.text,
                                  );
                                  if (ctx.mounted) {
                                    Navigator.of(ctx).pop(true);
                                  }
                                } catch (e) {
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Gagal menyimpan profil: ${formatErrorMessage(e)}',
                                        ),
                                      ),
                                    );
                                  }
                                } finally {
                                  if (ctx.mounted) {
                                    setModalState(() => isSaving = false);
                                  }
                                }
                              },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    phoneCtrl.dispose();

    if (updated == true && mounted) {
      await _loadProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil berhasil diperbarui!')),
        );
      }
    }
  }

  Future<void> _openBlockedUsersSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        List<Map<String, String>>? blockedList;
        bool loading = true;
        bool initialized = false;

        return StatefulBuilder(
          builder: (ctx, setModalState) {
            if (!initialized) {
              initialized = true;
              SupabaseService.fetchBlockedUsers().then((list) {
                if (ctx.mounted) {
                  setModalState(() {
                    blockedList = list;
                    loading = false;
                  });
                }
              });
            }

            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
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
                    const SizedBox(height: 16),
                    const Text(
                      'Pengguna diblokir',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Postingan dari pengguna di bawah ini disembunyikan dari Berandamu.',
                      style: TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                    const SizedBox(height: 16),
                    if (loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: CircularProgressIndicator(color: AppColors.green),
                        ),
                      )
                    else if (blockedList == null || blockedList!.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          'Belum ada pengguna yang diblokir.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted, fontSize: 14),
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 320),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: blockedList!.length,
                          separatorBuilder: (_, _) =>
                              const Divider(color: AppColors.cream, height: 1),
                          itemBuilder: (_, index) {
                            final item = blockedList![index];
                            final id = item['id'] ?? '';
                            final name = item['name'] ?? 'Pengguna Findr';
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                              trailing: TextButton(
                                onPressed: () async {
                                  try {
                                    await SupabaseService.unblockUser(id);
                                    setModalState(() {
                                      blockedList = blockedList!
                                          .where((u) => u['id'] != id)
                                          .toList();
                                    });
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Blokir terhadap $name dibuka.',
                                          ),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Gagal membuka blokir: ${formatErrorMessage(e)}',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                                child: const Text(
                                  'Buka blokir',
                                  style: TextStyle(
                                    color: AppColors.green,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openDeleteAccountDialog() async {
    final confirmCtrl = TextEditingController();
    bool isDeleting = false;

    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final canDelete = confirmCtrl.text.trim().toUpperCase() == 'HAPUS';
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Hapus akun secara permanen?',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.danger,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tindakan ini tidak dapat dibatalkan. Profil, seluruh laporan barang, dan riwayat klaimmu akan dihapus permanen.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.45),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Ketik HAPUS untuk melanjutkan:',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: confirmCtrl,
                    enabled: !isDeleting,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: InputDecoration(
                      hintText: 'HAPUS',
                      filled: true,
                      fillColor: AppColors.cream,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFD6DDD2)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.danger,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isDeleting ? null : () => Navigator.of(ctx).pop(false),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
                TextButton(
                  onPressed: (!canDelete || isDeleting)
                      ? null
                      : () async {
                          setDialogState(() => isDeleting = true);
                          try {
                            await SupabaseService.deleteAccount();
                            if (ctx.mounted) {
                              Navigator.of(ctx).pop(true);
                            }
                          } catch (e) {
                            setDialogState(() => isDeleting = false);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Gagal menghapus akun: ${formatErrorMessage(e)}',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                  child: Text(
                    isDeleting ? 'Menghapus…' : 'Hapus permanen',
                    style: TextStyle(
                      color: (canDelete && !isDeleting)
                          ? AppColors.danger
                          : AppColors.muted,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    confirmCtrl.dispose();

    if (deleted == true && mounted) {
      isSignedInNotifier.value = false;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun kamu berhasil dihapus secara permanen.'),
        ),
      );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    }
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color iconColor = AppColors.green,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
          child: ValueListenableBuilder<bool>(
            valueListenable: isSignedInNotifier,
            builder: (context, isSignedIn, _) {
              final user = SupabaseService.currentUser;
              final loggedIn = isSignedIn && user != null;
              final email = user?.email ?? '-';
              final metaName = (user?.userMetadata?['full_name'] as String?)?.trim();
              final name = (_profileName != null && _profileName!.isNotEmpty)
                  ? _profileName!
                  : (metaName != null && metaName.isNotEmpty)
                      ? metaName
                      : (user != null ? email.split('@').first : 'Pengguna Findr');

              final initials = name.trim().isNotEmpty
                  ? name
                      .trim()
                      .split(' ')
                      .map((w) => w.isNotEmpty ? w[0] : '')
                      .take(2)
                      .join()
                      .toUpperCase()
                  : 'U';

              final metaPhone = (user?.userMetadata?['phone'] as String?)?.trim();
              final resolvedPhone = (_profilePhone != null && _profilePhone!.isNotEmpty)
                  ? _profilePhone!
                  : (metaPhone != null && metaPhone.isNotEmpty)
                      ? metaPhone
                      : 'Belum ditambahkan';

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppHeading(
                    title: 'Ruang pribadi',
                    subtitle: 'Senang bisa saling membantu.',
                  ),
                  const SizedBox(height: 20),

                  // Lime Profile Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.lime,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loggedIn ? initials : '?',
                          style: const TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w900,
                            color: AppColors.green,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          loggedIn ? name : 'Halo, teman findr!',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          loggedIn
                              ? 'Anggota komunitas findr'
                              : 'Masuk dan bantu barang kembali.',
                          style: const TextStyle(
                            color: AppColors.green,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (loggedIn) ...[
                    AppPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildAccountInfo('Email', email),
                          const SizedBox(height: 14),
                          const Divider(color: AppColors.cream, height: 1),
                          const SizedBox(height: 14),
                          _buildAccountInfo('Nomor HP', resolvedPhone),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Privasi & Keamanan',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _buildMenuTile(
                            icon: Icons.privacy_tip_outlined,
                            title: 'Kebijakan Privasi',
                            subtitle: 'Penggunaan data & pedoman komunitas',
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const PrivacyPolicyPage(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 6),
                          const Divider(color: AppColors.cream, height: 1),
                          const SizedBox(height: 6),
                          _buildMenuTile(
                            icon: Icons.block_rounded,
                            title: 'Pengguna diblokir',
                            subtitle: 'Kelola daftar akun yang disembunyikan',
                            onTap: _openBlockedUsersSheet,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppPrimaryButton(
                      label: 'Edit profil & nomor HP',
                      onPressed: () => _openEditProfileSheet(name, resolvedPhone),
                    ),
                    const SizedBox(height: 10),
                    AppOutlinedButton(
                      label: 'Keluar dari akun',
                      textColor: AppColors.ink,
                      borderColor: const Color(0xFFD6DDD2),
                      onPressed: () async {
                        final confirmed = await showAppConfirmDialog(
                          context: context,
                          title: 'Keluar dari akun?',
                          content: 'Kamu tetap bisa menjelajahi barang setelah keluar.',
                        );
                        if (confirmed == true) {
                          await SupabaseService.signOut();
                          isSignedInNotifier.value = false;
                          if (context.mounted) {
                            Navigator.of(context).pushAndRemoveUntil(
                              MaterialPageRoute(
                                builder: (_) => const LoginPage(),
                              ),
                              (route) => false,
                            );
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    AppOutlinedButton(
                      label: 'Hapus akun',
                      textColor: AppColors.danger,
                      borderColor: const Color(0xFFF1D4D0),
                      onPressed: _openDeleteAccountDialog,
                    ),
                  ] else ...[
                    AppPanel(
                      child: _buildMenuTile(
                        icon: Icons.privacy_tip_outlined,
                        title: 'Kebijakan Privasi',
                        subtitle: 'Penggunaan data & pedoman komunitas Findr',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const PrivacyPolicyPage(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppPrimaryButton(
                      label: 'Masuk',
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const LoginPage(),
                          ),
                        );
                        _loadProfile();
                      },
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: TextButton(
                        onPressed: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const RegisterPage(),
                            ),
                          );
                          _loadProfile();
                        },
                        child: const Text(
                          'Belum punya akun? Daftar',
                          style: TextStyle(
                            color: AppColors.green,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildAccountInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
