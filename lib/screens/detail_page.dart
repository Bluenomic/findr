import 'package:flutter/material.dart';
import '../config/supabase_config.dart';
import '../models/sample_data.dart';
import '../services/supabase_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_widgets.dart';
import '../widgets/contact_sheet.dart';
import 'claim_page.dart';
import 'incoming_claims_page.dart';
import 'login_page.dart';

class DetailPage extends StatefulWidget {
  final Item item;
  final bool isOwn;
  final String origin;

  const DetailPage({
    super.key,
    required this.item,
    this.isOwn = false,
    this.origin = 'home',
  });

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  late Item _item;
  String? _userClaimStatus; // 'menunggu', 'disetujui', 'ditolak', atau null
  bool _isCheckingClaim = false;
  bool _isUpdatingStatus = false;

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    _checkClaimStatus();
  }

  Future<void> _checkClaimStatus() async {
    final itemId = _item.id;
    if (itemId == null || itemId.isEmpty) return;
    if (!_item.found) return;

    final currentUserId = SupabaseService.currentUser?.id;
    if (currentUserId == null) return;
    if (_item.reporterId == currentUserId) return;

    setState(() => _isCheckingClaim = true);
    try {
      final status = await SupabaseService.getUserClaimStatus(itemId);
      if (mounted) {
        setState(() => _userClaimStatus = status);
      }
    } finally {
      if (mounted) {
        setState(() => _isCheckingClaim = false);
      }
    }
  }

  void _openContactReporter({bool isApprovedClaim = false}) {
    final reporterName = _item.reporterName?.isNotEmpty == true
        ? _item.reporterName!
        : 'Pelapor';
    final message = isApprovedClaim
        ? 'Halo $reporterName, klaim saya di Findr untuk barang "${_item.title}" sudah disetujui. Kapan saya bisa mengambil barangnya?'
        : 'Halo $reporterName, saya melihat laporan Anda di Findr mengenai "${_item.title}". Apakah barang ini masih belum ditemukan?';

    showContactBottomSheet(
      context: context,
      title: isApprovedClaim ? 'Kontak Penemu' : 'Kontak Pelapor',
      contactName: reporterName,
      phone: _item.reporterPhone,
      userId: _item.reporterId,
      whatsappMessage: message,
    );
  }

  Future<void> _updateStatus(String newStatus) async {
    final itemId = _item.id;
    if (itemId == null || itemId.isEmpty) return;

    final isCancel = newStatus == 'dibatalkan';
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: isCancel ? 'Batalkan laporan?' : 'Tandai laporan selesai?',
      content: isCancel
          ? 'Laporan yang dibatalkan akan disembunyikan dari Beranda dan tidak lagi menerima klaim baru.'
          : 'Laporan akan ditandai selesai dan disembunyikan dari daftar barang aktif di Beranda.',
      confirmLabel: isCancel ? 'Ya, batalkan' : 'Ya, selesai',
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isUpdatingStatus = true);
    try {
      if (SupabaseConfig.isInitialized) {
        await SupabaseService.updateItemStatus(
          itemId: itemId,
          status: newStatus,
        );
      }
      if (!mounted) return;
      setState(() {
        _item = _item.copyWith(status: newStatus);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isCancel
                ? 'Laporan berhasil dibatalkan.'
                : 'Laporan berhasil ditandai selesai.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      await showAppNoticeDialog(
        context: context,
        title: 'Gagal memperbarui laporan',
        message: formatErrorMessage(e),
      );
    } finally {
      if (mounted) setState(() => _isUpdatingStatus = false);
    }
  }

  static const List<String> _reportReasons = [
    'Konten tidak pantas, kekerasan, atau SARA',
    'Penipuan atau spam',
    'Informasi palsu / barang fiktif',
    'Data pribadi sensitif terbuka (KTP/SIM/Kartu)',
    'Lainnya',
  ];

  Future<void> _openReportItemSheet() async {
    if (!SupabaseService.isAuthenticated) {
      await showAppNoticeDialog(
        context: context,
        title: 'Perlu masuk',
        message: 'Masuk ke akun Findr terlebih dahulu untuk melaporkan postingan.',
      );
      return;
    }

    final itemId = _item.id;
    if (itemId == null || itemId.isEmpty) return;

    String selectedReason = _reportReasons.first;
    final detailsCtrl = TextEditingController();
    bool isSubmitting = false;

    final reported = await showModalBottomSheet<bool>(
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
                child: SingleChildScrollView(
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
                        'Laporkan postingan',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Pilih alasan pelaporan. Postingan ini akan langsung disembunyikan dari Berandamu.',
                        style: TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                      const SizedBox(height: 12),
                      ..._reportReasons.map((reason) {
                        final isSelected = selectedReason == reason;
                        return InkWell(
                          onTap: () => setModalState(() => selectedReason = reason),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFEFF5ED)
                                  : AppColors.cream,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.green
                                    : const Color(0xFFE2E7DE),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isSelected
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.radio_button_off_rounded,
                                  size: 20,
                                  color: isSelected
                                      ? AppColors.green
                                      : AppColors.muted,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    reason,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      TextField(
                        controller: detailsCtrl,
                        minLines: 2,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: 'Keterangan tambahan (opsional)',
                          hintText: 'Jelaskan detail pelanggaran…',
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
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppPrimaryButton(
                        label: isSubmitting ? 'Mengirim…' : 'Kirim laporan',
                        onPressed: isSubmitting
                            ? () {}
                            : () async {
                                setModalState(() => isSubmitting = true);
                                try {
                                  await SupabaseService.reportItem(
                                    itemId: itemId,
                                    reason: selectedReason,
                                    details: detailsCtrl.text,
                                  );
                                  if (ctx.mounted) {
                                    Navigator.of(ctx).pop(true);
                                  }
                                } catch (e) {
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Gagal mengirim laporan: ${formatErrorMessage(e)}',
                                        ),
                                      ),
                                    );
                                  }
                                } finally {
                                  if (ctx.mounted) {
                                    setModalState(() => isSubmitting = false);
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

    detailsCtrl.dispose();

    if (reported == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Terima kasih. Laporan diterima dan postingan disembunyikan dari Beranda.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _blockReporter() async {
    if (!SupabaseService.isAuthenticated) {
      await showAppNoticeDialog(
        context: context,
        title: 'Perlu masuk',
        message: 'Masuk ke akun Findr terlebih dahulu untuk memblokir pengguna.',
      );
      return;
    }

    final reporterId = _item.reporterId;
    if (reporterId == null || reporterId.isEmpty) return;

    final reporterName = _item.reporterName?.isNotEmpty == true
        ? _item.reporterName!
        : 'pengguna ini';

    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Blokir $reporterName?',
      content:
          'Semua postingan dari $reporterName akan disembunyikan dari Berandamu. Kamu bisa membuka blokir kapan saja di tab Akun.',
      confirmLabel: 'Ya, blokir',
    );
    if (confirmed != true || !mounted) return;

    try {
      await SupabaseService.blockUser(reporterId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$reporterName berhasil diblokir.'),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      await showAppNoticeDialog(
        context: context,
        title: 'Gagal memblokir pengguna',
        message: formatErrorMessage(e),
      );
    }
  }

  void _openPhotoPreview() {
    if (_item.photo.isEmpty) return;
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: ItemPhotoWidget(
                  photo: _item.photo,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 40,
              right: 16,
              child: CircleAvatar(
                backgroundColor: Colors.black54,
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomStickyBar(BuildContext context, bool effectiveIsOwn) {
    final action = _buildActionButtons(context, effectiveIsOwn);
    if (action == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE8EDE5), width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: action,
      ),
    );
  }

  Widget? _buildActionButtons(BuildContext context, bool effectiveIsOwn) {
    // 1. Barang milik sendiri
    if (effectiveIsOwn) {
      if (_item.found) {
        return AppPrimaryButton(
          label: 'Lihat klaim masuk',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => IncomingClaimsPage(item: _item),
              ),
            );
          },
        );
      }

      if (_item.isActive) {
        return AppPrimaryButton(
          label: _isUpdatingStatus ? 'Memperbarui…' : 'Tandai sudah ditemukan',
          onPressed: _isUpdatingStatus ? () {} : () => _updateStatus('selesai'),
        );
      }

      return _buildStatusBanner(
        icon: _item.status == 'selesai'
            ? Icons.check_circle_rounded
            : Icons.cancel_rounded,
        text: _item.status == 'selesai'
            ? 'Laporan sudah ditandai selesai'
            : 'Laporan telah dibatalkan',
        isDanger: _item.status == 'dibatalkan',
      );
    }

    // 2. Barang Ditemukan (Orang lain dapat mengajukan klaim)
    if (_item.found) {
      return ValueListenableBuilder<bool>(
        valueListenable: isSignedInNotifier,
        builder: (context, isSignedIn, _) {
          if (!isSignedIn) {
            return AppPrimaryButton(
              label: 'Masuk untuk mengajukan klaim',
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                );
                _checkClaimStatus();
              },
            );
          }

          if (_isCheckingClaim) {
            return const SizedBox(
              height: 52,
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: AppColors.green,
                    strokeWidth: 2.5,
                  ),
                ),
              ),
            );
          }

          if (_userClaimStatus == 'disetujui') {
            final reporterName = _item.reporterName?.isNotEmpty == true
                ? _item.reporterName!
                : 'Penemu';
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildStatusBanner(
                  icon: Icons.verified_rounded,
                  text: 'Klaimmu disetujui oleh penemu!',
                ),
                const SizedBox(height: 10),
                AppPrimaryButton(
                  label: 'Hubungi penemu · $reporterName',
                  onPressed: () => _openContactReporter(isApprovedClaim: true),
                ),
              ],
            );
          }

          if (_userClaimStatus == 'menunggu') {
            return _buildStatusBanner(
              icon: Icons.schedule_rounded,
              text: 'Klaim diajukan (Menunggu persetujuan)',
            );
          }

          if (_userClaimStatus == 'ditolak') {
            return _buildStatusBanner(
              icon: Icons.cancel_outlined,
              text: 'Pengajuan klaim sebelumnya ditolak',
              isDanger: true,
            );
          }

          if (!_item.isActive) {
            return _buildStatusBanner(
              icon: Icons.info_outline_rounded,
              text: 'Laporan ini sudah ${formatItemStatusLabel(_item.status).toLowerCase()}',
              isDanger: _item.status == 'dibatalkan',
            );
          }

          return AppPrimaryButton(
            label: 'Ini barang saya',
            onPressed: () async {
              final claimed = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => ClaimPage(item: _item),
                ),
              );
              if (claimed == true && mounted) {
                setState(() => _userClaimStatus = 'menunggu');
              }
            },
          );
        },
      );
    }

    // 3. Barang Hilang (Menghubungi pelapor)
    if (!_item.isActive) {
      return _buildStatusBanner(
        icon: Icons.check_circle_outline_rounded,
        text: 'Laporan ini sudah ${formatItemStatusLabel(_item.status).toLowerCase()}',
        isDanger: _item.status == 'dibatalkan',
      );
    }

    return ValueListenableBuilder<bool>(
      valueListenable: isSignedInNotifier,
      builder: (context, isSignedIn, _) {
        if (!isSignedIn) {
          return AppPrimaryButton(
            label: 'Masuk untuk melihat kontak',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LoginPage()),
              );
            },
          );
        }

        final reporterName = _item.reporterName?.isNotEmpty == true
            ? _item.reporterName!
            : 'Pelapor';

        return AppPrimaryButton(
          label: 'Hubungi pelapor · $reporterName',
          onPressed: () => _openContactReporter(),
        );
      },
    );
  }

  Widget _buildStatusBanner({
    required IconData icon,
    required String text,
    bool isDanger = false,
  }) {
    final bg = isDanger ? AppColors.dangerBg : const Color(0xFFEFF5ED);
    final border = isDanger ? const Color(0xFFF1D4D0) : const Color(0xFFD2E1CC);
    final fg = isDanger ? AppColors.danger : AppColors.green;

    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: fg,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveIsOwn = widget.isOwn ||
        (SupabaseService.currentUser != null &&
            _item.reporterId != null &&
            _item.reporterId == SupabaseService.currentUser!.id);

    final descriptionText = _item.description.trim().isNotEmpty
        ? _item.description.trim()
        : 'Tidak ada deskripsi tambahan dari pelapor.';

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        title: const Text(
          'Detail barang',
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
        actions: [
          if (!effectiveIsOwn)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: AppColors.ink),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              onSelected: (value) {
                if (value == 'report') {
                  _openReportItemSheet();
                } else if (value == 'block') {
                  _blockReporter();
                }
              },
              itemBuilder: (ctx) => [
                const PopupMenuItem<String>(
                  value: 'report',
                  child: Row(
                    children: [
                      Icon(Icons.flag_outlined, color: AppColors.danger, size: 20),
                      SizedBox(width: 10),
                      Text('Laporkan postingan'),
                    ],
                  ),
                ),
                if (_item.reporterId != null && _item.reporterId!.isNotEmpty)
                  const PopupMenuItem<String>(
                    value: 'block',
                    child: Row(
                      children: [
                        Icon(Icons.block_rounded, color: AppColors.danger, size: 20),
                        SizedBox(width: 10),
                        Text('Blokir pengguna ini'),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
      bottomNavigationBar: _buildBottomStickyBar(context, effectiveIsOwn),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Foto Barang Besar (ketuk untuk zoom)
              GestureDetector(
                onTap: _item.photo.isNotEmpty ? _openPhotoPreview : null,
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        height: 320,
                        width: double.infinity,
                        color: AppColors.photoBg,
                        child: ItemPhotoWidget(
                          photo: _item.photo,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    if (_item.photo.isNotEmpty)
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.zoom_in_rounded, color: Colors.white, size: 16),
                              SizedBox(width: 4),
                              Text(
                                'Perbesar',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Status Badges
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  AppBadge(
                    text: _item.found ? 'BARANG DITEMUKAN' : 'BARANG HILANG',
                    backgroundColor:
                        _item.found ? AppColors.lime : const Color(0xFFFFE8D6),
                    textColor:
                        _item.found ? AppColors.green : AppColors.lostBadge,
                  ),
                  if (!_item.isActive)
                    AppBadge(
                      text: formatItemStatusLabel(_item.status).toUpperCase(),
                      backgroundColor: _item.status == 'dibatalkan'
                          ? AppColors.dangerBg
                          : AppColors.badgeBg,
                      textColor: _item.status == 'dibatalkan'
                          ? AppColors.danger
                          : AppColors.green,
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Judul Barang
              Text(
                _item.title,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 6),

              // Lokasi dan Waktu Nyata
              Text(
                '${_item.location}, ${_item.city}  •  ${formatRelativeTime(_item.createdAt)}',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 18),

              // Panel Rincian Barang
              AppPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Kategori', _item.category),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      'Status laporan',
                      formatItemStatusLabel(_item.status),
                    ),
                    const SizedBox(height: 14),
                    const Divider(color: AppColors.cream, height: 1),
                    const SizedBox(height: 14),
                    const Text(
                      'Tentang barang',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      descriptionText,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Panel Pelapor
              AppPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      effectiveIsOwn
                          ? 'Dilaporkan oleh kamu'
                          : 'Dilaporkan oleh ${_item.reporterName?.isNotEmpty == true ? _item.reporterName : "Pengguna Findr"}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Anggota komunitas findr',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Opsi Batalkan Laporan untuk pemilik laporan yang masih aktif
              if (effectiveIsOwn && _item.isActive) ...[
                AppOutlinedButton(
                  label: _isUpdatingStatus ? 'Memproses…' : 'Batalkan laporan',
                  textColor: AppColors.danger,
                  borderColor: const Color(0xFFF1D4D0),
                  onPressed: _isUpdatingStatus
                      ? () {}
                      : () => _updateStatus('dibatalkan'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
