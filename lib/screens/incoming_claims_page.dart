import 'package:flutter/material.dart';
import '../config/supabase_config.dart';
import '../models/sample_data.dart';
import '../services/supabase_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_widgets.dart';
import '../widgets/contact_sheet.dart';

class IncomingClaimsPage extends StatefulWidget {
  final Item item;

  const IncomingClaimsPage({
    super.key,
    required this.item,
  });

  @override
  State<IncomingClaimsPage> createState() => _IncomingClaimsPageState();
}

class _IncomingClaimsPageState extends State<IncomingClaimsPage> {
  List<ClaimItem> _claims = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadClaims();
  }

  Future<void> _loadClaims() async {
    final itemId = widget.item.id;
    if (itemId == null || itemId.isEmpty || !SupabaseConfig.isInitialized) {
      if (mounted) {
        setState(() {
          _claims = [];
          _isLoading = false;
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await SupabaseService.fetchClaimsForItem(itemId);
      if (mounted) {
        setState(() {
          _claims = data.map((m) => ClaimItem.fromMap(m)).toList();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = formatErrorMessage(e);
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Color _badgeBg(String status) {
    switch (status.toLowerCase()) {
      case 'disetujui':
        return AppColors.lime;
      case 'ditolak':
        return AppColors.dangerBg;
      default:
        return const Color(0xFFFFF4DC);
    }
  }

  Color _badgeText(String status) {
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
    final waitingCount =
        _claims.where((c) => c.status.toLowerCase() == 'menunggu').length;
    final subtitleText = _claims.isEmpty
        ? 'Belum ada pengajuan klaim untuk barang ini.'
        : waitingCount > 0
            ? '$waitingCount klaim menunggu tinjauan dari total ${_claims.length} klaim.'
            : '${_claims.length} klaim sudah masuk untuk barang ini.';

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        title: const Text(
          'Klaim masuk',
          style: TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.ink, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadClaims,
          color: AppColors.green,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppHeading(
                  title: 'Temukan pemiliknya',
                  subtitle: subtitleText,
                ),
                const SizedBox(height: 10),
                Text(
                  widget.item.title,
                  style: const TextStyle(
                    color: AppColors.green,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 18),
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.green),
                    ),
                  )
                else if (_errorMessage != null)
                  ErrorRetryState(
                    message: _errorMessage!,
                    onRetry: _loadClaims,
                  )
                else if (_claims.isEmpty)
                  const EmptyState(
                    title: 'Belum ada klaim masuk',
                    subtitle:
                        'Jika ada pengguna yang merasa memiliki barang ini, pengajuan bukti mereka akan muncul di sini.',
                  )
                else
                  ..._claims.map(
                    (claim) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: AppPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppBadge(
                              text: claim.status.toUpperCase(),
                              backgroundColor: _badgeBg(claim.status),
                              textColor: _badgeText(claim.status),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              claim.claimantName,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Mengirim bukti kepemilikan  •  ${formatRelativeTime(claim.createdAt)}',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              claim.evidence,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 13.5,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(50, 30),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () async {
                                  final changed = await Navigator.of(context).push<bool>(
                                    MaterialPageRoute(
                                      builder: (_) => ReviewClaimPage(
                                        claim: claim,
                                        item: widget.item,
                                      ),
                                    ),
                                  );
                                  if (changed == true) {
                                    _loadClaims();
                                  }
                                },
                                child: const Text(
                                  'Lihat detail & bukti →',
                                  style: TextStyle(
                                    color: AppColors.green,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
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

class ReviewClaimPage extends StatefulWidget {
  final ClaimItem claim;
  final Item item;

  const ReviewClaimPage({
    super.key,
    required this.claim,
    required this.item,
  });

  @override
  State<ReviewClaimPage> createState() => _ReviewClaimPageState();
}

class _ReviewClaimPageState extends State<ReviewClaimPage> {
  late String _status;
  bool _isProcessing = false;
  bool _hasChanged = false;

  @override
  void initState() {
    super.initState();
    _status = widget.claim.status;
  }

  Future<void> _approveClaim() async {
    final itemId = widget.item.id;
    if (itemId == null || itemId.isEmpty) return;

    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Setujui klaim ini?',
      content:
          'Pastikan bukti ${widget.claim.claimantName} cocok dengan barang yang kamu temukan. Klaim lain yang menunggu akan otomatis ditolak dan laporan ditandai selesai.',
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isProcessing = true);
    try {
      await SupabaseService.approveClaim(
        claimId: widget.claim.id,
        itemId: itemId,
      );
      if (!mounted) return;
      setState(() {
        _status = 'disetujui';
        _hasChanged = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Klaim disetujui! Kamu sekarang bisa menghubungi pemiliknya.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      await showAppNoticeDialog(
        context: context,
        title: 'Gagal memproses klaim',
        message: formatErrorMessage(e),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _rejectClaim() async {
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Tolak klaim ini?',
      content:
          'Status klaim dari ${widget.claim.claimantName} akan diubah menjadi ditolak.',
      confirmLabel: 'Ya, tolak',
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isProcessing = true);
    try {
      await SupabaseService.rejectClaim(widget.claim.id);
      if (!mounted) return;
      setState(() {
        _status = 'ditolak';
        _hasChanged = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Klaim telah ditolak.')),
      );
    } catch (e) {
      if (!mounted) return;
      await showAppNoticeDialog(
        context: context,
        title: 'Gagal menolak klaim',
        message: formatErrorMessage(e),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _contactClaimant() {
    showContactBottomSheet(
      context: context,
      title: 'Kontak Pengklaim',
      subtitle: 'Hubungi ${widget.claim.claimantName} untuk serah-terima barang',
      contactName: widget.claim.claimantName,
      userId: widget.claim.claimantId,
      whatsappMessage:
          'Halo ${widget.claim.claimantName}, klaim Anda di Findr untuk barang "${widget.item.title}" telah saya setujui. Mari koordinasikan penyerahan barangnya.',
    );
  }

  Color _badgeBg(String status) {
    switch (status.toLowerCase()) {
      case 'disetujui':
        return AppColors.lime;
      case 'ditolak':
        return AppColors.dangerBg;
      default:
        return const Color(0xFFFFF4DC);
    }
  }

  Color _badgeText(String status) {
    switch (status.toLowerCase()) {
      case 'disetujui':
        return AppColors.green;
      case 'ditolak':
        return AppColors.danger;
      default:
        return const Color(0xFF946200);
    }
  }

  String _badgeLabel(String status) {
    switch (status.toLowerCase()) {
      case 'disetujui':
        return 'DISETUJUI';
      case 'ditolak':
        return 'DITOLAK';
      default:
        return 'MENUNGGU PERSETUJUAN';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWaiting = _status.toLowerCase() == 'menunggu';
    final isApproved = _status.toLowerCase() == 'disetujui';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_hasChanged);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          backgroundColor: AppColors.cream,
          elevation: 0,
          title: const Text(
            'Detail klaim',
            style: TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.ink, size: 20),
            onPressed: () => Navigator.of(context).pop(_hasChanged),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppHeading(
                  title: 'Periksa dengan teliti',
                  subtitle: 'Cocokkan bukti dengan barang yang kamu simpan.',
                ),
                const SizedBox(height: 18),
                AppPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.claim.claimantName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Diajukan ${formatRelativeTime(widget.claim.createdAt)}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 10),
                      AppBadge(
                        text: _badgeLabel(_status),
                        backgroundColor: _badgeBg(_status),
                        textColor: _badgeText(_status),
                      ),
                      const SizedBox(height: 14),
                      const Divider(color: AppColors.cream, height: 1),
                      const SizedBox(height: 14),
                      const Text(
                        'Bukti kepemilikan',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.claim.evidence,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                if (isWaiting) ...[
                  AppPrimaryButton(
                    label: _isProcessing ? 'Memproses…' : 'Setujui klaim',
                    onPressed: _isProcessing ? () {} : _approveClaim,
                  ),
                  const SizedBox(height: 12),
                  AppOutlinedButton(
                    label: 'Tolak klaim',
                    textColor: AppColors.danger,
                    borderColor: const Color(0xFFF1D4D0),
                    onPressed: _isProcessing ? () {} : _rejectClaim,
                  ),
                ] else if (isApproved) ...[
                  AppPrimaryButton(
                    label: 'Hubungi pengklaim · ${widget.claim.claimantName}',
                    onPressed: _contactClaimant,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
