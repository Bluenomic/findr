import 'package:flutter/material.dart';
import '../config/supabase_config.dart';
import '../models/sample_data.dart';
import '../services/supabase_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_widgets.dart';
import 'detail_page.dart';
import 'login_page.dart';

class ClaimsPage extends StatefulWidget {
  const ClaimsPage({super.key});

  @override
  State<ClaimsPage> createState() => ClaimsPageState();
}

class ClaimsPageState extends State<ClaimsPage> {
  List<ClaimItem> _myClaims = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    isSignedInNotifier.addListener(_onAuthChanged);
    loadClaims();
  }

  @override
  void dispose() {
    isSignedInNotifier.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    loadClaims();
  }

  Future<void> loadClaims() async {
    if (!mounted) return;
    final user = SupabaseService.currentUser;
    if (!SupabaseConfig.isInitialized || user == null) {
      if (mounted) {
        setState(() {
          _myClaims = [];
          _errorMessage = null;
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await SupabaseService.fetchUserClaims();
      if (mounted) {
        setState(() {
          _myClaims = data.map((m) => ClaimItem.fromMap(m)).toList();
        });
      }
    } catch (e) {
      debugPrint('Error loading user claims: $e');
      if (mounted) {
        setState(() {
          _errorMessage = formatErrorMessage(e);
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Color _claimBadgeBg(String status) {
    switch (status.toLowerCase()) {
      case 'disetujui':
        return AppColors.lime;
      case 'ditolak':
        return AppColors.dangerBg;
      default:
        return const Color(0xFFFFF4DC);
    }
  }

  Color _claimBadgeText(String status) {
    switch (status.toLowerCase()) {
      case 'disetujui':
        return AppColors.green;
      case 'ditolak':
        return AppColors.danger;
      default:
        return const Color(0xFF946200);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: loadClaims,
          color: AppColors.green,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
            child: ValueListenableBuilder<bool>(
              valueListenable: isSignedInNotifier,
              builder: (context, isSignedIn, _) {
                final user = SupabaseService.currentUser;
                if (!isSignedIn || user == null) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppHeading(
                        title: 'Klaim saya',
                        subtitle: 'Pantau perjalanan barangmu kembali.',
                      ),
                      const SizedBox(height: 20),
                      AppPanel(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 38,
                              color: AppColors.green,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Klaimmu ada di sini',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Masuk untuk melihat klaim kepemilikan.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppPrimaryButton(
                        label: 'Masuk',
                        onPressed: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LoginPage(),
                            ),
                          );
                          loadClaims();
                        },
                      ),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppHeading(
                      title: 'Klaim saya',
                      subtitle: 'Pantau perjalanan barangmu kembali.',
                    ),
                    const SizedBox(height: 20),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: CircularProgressIndicator(color: AppColors.green),
                        ),
                      )
                    else if (_errorMessage != null)
                      ErrorRetryState(
                        message: _errorMessage!,
                        onRetry: loadClaims,
                      )
                    else if (_myClaims.isEmpty)
                      const EmptyState(
                        title: 'Belum ada klaim',
                        subtitle:
                            'Kamu belum mengajukan klaim untuk barang apapun. Klaim yang kamu ajukan akan muncul dan dipantau di sini.',
                      )
                    else ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AppBadge(
                          text: '${_myClaims.length} KLAIM DIAJUKAN',
                          backgroundColor: AppColors.lime,
                          textColor: AppColors.green,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._myClaims.map((claim) {
                        final item = claim.item ??
                            Item(
                              id: claim.itemId,
                              title: 'Barang Terkait',
                              category: 'Lainnya',
                              location: '-',
                              found: true,
                              photo: '',
                              description: 'Klaim diajukan: ${claim.evidence}',
                            );
                        final isApproved =
                            claim.status.toLowerCase() == 'disetujui';

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Material(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => DetailPage(
                                      item: item,
                                      isOwn: false,
                                      origin: 'claims',
                                    ),
                                  ),
                                );
                                loadClaims();
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isApproved
                                        ? const Color(0xFFC4DFB9)
                                        : const Color(0xFFE8ECE5),
                                  ),
                                ),
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(14),
                                          child: Container(
                                            width: 72,
                                            height: 72,
                                            color: AppColors.photoBg,
                                            child: ItemPhotoWidget(
                                              photo: item.photo,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              AppBadge(
                                                text: item.found
                                                    ? 'DITEMUKAN'
                                                    : 'HILANG',
                                                backgroundColor: item.found
                                                    ? AppColors.badgeBg
                                                    : const Color(0xFFFFE8D6),
                                                textColor: item.found
                                                    ? AppColors.green
                                                    : AppColors.lostBadge,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                item.title,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.ink,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${item.location}  •  ${formatRelativeTime(claim.createdAt)}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.muted,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          color: AppColors.muted,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    const Divider(color: AppColors.cream, height: 1),
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Bukti: ${claim.evidence}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.muted,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        AppBadge(
                                          text: claim.status.toUpperCase(),
                                          backgroundColor:
                                              _claimBadgeBg(claim.status),
                                          textColor:
                                              _claimBadgeText(claim.status),
                                        ),
                                      ],
                                    ),
                                    if (isApproved) ...[
                                      const SizedBox(height: 10),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEFF5ED),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Row(
                                          children: [
                                            Icon(
                                              Icons.chat_bubble_outline_rounded,
                                              size: 16,
                                              color: AppColors.green,
                                            ),
                                            SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                'Ketuk kartu untuk melihat kontak penemu & serah-terima.',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.green,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
