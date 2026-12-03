import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

class SupabaseService {
  static SupabaseClient get _client => SupabaseConfig.client;

  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'phone': phone ?? '',
      },
    );

    if (response.user != null && response.session != null) {
      try {
        await _client.from('profiles').upsert({
          'id': response.user!.id,
          'full_name': fullName,
          'phone': phone ?? '',
        });
      } catch (e) {
        debugPrint('Catatan RLS profiles: $e');
      }
    }

    return response;
  }

  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  static Future<void> signOut() async {
    await _client.auth.signOut();
  }

  static const String passwordResetRedirectUrl = 'com.imamdm.findr://reset-password';

  static Future<void> resetPassword(String email) async {
    await _client.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: passwordResetRedirectUrl,
    );
  }

  static Future<void> updatePassword(String newPassword) async {
    await _client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }

  static Future<void> deleteAccount() async {
    final user = currentUser;
    if (user == null) {
      throw Exception('Harus masuk terlebih dahulu untuk menghapus akun.');
    }
    await _client.rpc('delete_user_account');
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Sesi sudah tidak valid setelah akun dihapus di server.
    }
  }

  static User? get currentUser =>
      SupabaseConfig.isInitialized ? _client.auth.currentUser : null;

  static bool get isAuthenticated => currentUser != null;

  static Future<Map<String, dynamic>?> fetchCurrentUserProfile() async {
    final user = currentUser;
    if (user == null || !SupabaseConfig.isInitialized) return null;
    try {
      final res = await _client
          .from('profiles')
          .select('full_name, phone')
          .eq('id', user.id)
          .maybeSingle();
      return res != null ? Map<String, dynamic>.from(res) : null;
    } catch (e) {
      debugPrint('Error fetching current profile: $e');
      return null;
    }
  }

  static Future<void> updateUserProfile({
    required String fullName,
    required String phone,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw Exception('Harus masuk terlebih dahulu untuk mengubah profil.');
    }

    final cleanName = fullName.trim();
    final cleanPhone = phone.trim();

    await _client.auth.updateUser(
      UserAttributes(
        data: {
          'full_name': cleanName,
          'phone': cleanPhone,
        },
      ),
    );

    await _client.from('profiles').upsert({
      'id': user.id,
      'full_name': cleanName,
      'phone': cleanPhone,
    });
  }

  static Future<List<Map<String, dynamic>>> fetchItems({
    String? city,
    String? filter,
    String? search,
  }) async {
    var query = _client.from('items').select().eq('status', 'aktif');

    if (city != null && city.isNotEmpty) {
      query = query.ilike('city', city);
    }

    if (filter == 'Ditemukan') {
      query = query.eq('is_found', true);
    } else if (filter == 'Hilang') {
      query = query.eq('is_found', false);
    }

    if (search != null && search.trim().isNotEmpty) {
      query = query.or(
        'title.ilike.%$search%,description.ilike.%$search%,location.ilike.%$search%',
      );
    }

    final response = await query.order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<List<Map<String, dynamic>>> fetchUserReports() async {
    final user = currentUser;
    if (user == null) return [];

    final response = await _client
        .from('items')
        .select()
        .eq('reporter_id', user.id)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  static Future<List<Map<String, dynamic>>> fetchUserClaims() async {
    final user = currentUser;
    if (user == null) return [];

    final response = await _client
        .from('claims')
        .select('*, items(*)')
        .eq('claimant_id', user.id)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  static Future<List<Map<String, dynamic>>> fetchClaimsForItem(String itemId) async {
    final response = await _client
        .from('claims')
        .select()
        .eq('item_id', itemId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  static Future<void> approveClaim({
    required String claimId,
    required String itemId,
  }) async {
    // 1. Setujui klaim yang dipilih
    await _client
        .from('claims')
        .update({'status': 'disetujui'})
        .eq('id', claimId);

    // 2. Tolak klaim lain yang masih menunggu pada barang yang sama
    await _client
        .from('claims')
        .update({'status': 'ditolak'})
        .eq('item_id', itemId)
        .neq('id', claimId)
        .eq('status', 'menunggu');

    // 3. Tandai laporan barang menjadi selesai
    await _client
        .from('items')
        .update({'status': 'selesai'})
        .eq('id', itemId);
  }

  static Future<void> rejectClaim(String claimId) async {
    await _client
        .from('claims')
        .update({'status': 'ditolak'})
        .eq('id', claimId);
  }

  static Future<void> updateItemStatus({
    required String itemId,
    required String status,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw Exception('Harus masuk terlebih dahulu.');
    }

    await _client
        .from('items')
        .update({'status': status})
        .eq('id', itemId)
        .eq('reporter_id', user.id);
  }

  static Future<String> uploadPhoto(File file) async {
    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}_${file.path.split(Platform.pathSeparator).last}';
    final path = 'uploads/$fileName';

    await _client.storage.from('item-photos').upload(path, file);
    return _client.storage.from('item-photos').getPublicUrl(path);
  }

  static Future<void> createItem({
    required String title,
    required String category,
    required String city,
    required String location,
    required String description,
    required bool isFound,
    String? photoUrl,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw Exception('Harus masuk terlebih dahulu untuk membuat laporan.');
    }

    final reporterName = user.userMetadata?['full_name'] as String? ??
        (user.email?.split('@').first ?? 'Anggota Komunitas');

    await _client.from('items').insert({
      'title': title,
      'category': category,
      'city': city,
      'location': location,
      'description': description,
      'is_found': isFound,
      'photo_url': photoUrl,
      'reporter_id': user.id,
      'reporter_name': reporterName,
    });
  }

  static Future<String?> getUserPhone(String userId) async {
    try {
      final res = await _client
          .from('profiles')
          .select('phone')
          .eq('id', userId)
          .maybeSingle();
      if (res != null && res['phone'] != null) {
        final phone = res['phone'].toString().trim();
        if (phone.isNotEmpty) return phone;
      }
    } catch (e) {
      debugPrint('Error fetching user phone: $e');
    }
    return null;
  }

  static Future<String?> getReporterPhone(String reporterId) =>
      getUserPhone(reporterId);

  static Future<void> submitClaim({
    required String itemId,
    required String evidence,
  }) async {
    final user = currentUser;
    if (user == null) throw Exception('Harus masuk untuk mengajukan klaim.');

    final claimantName = user.userMetadata?['full_name'] as String? ??
        (user.email?.split('@').first ?? 'Pengguna Findr');

    await _client.from('claims').insert({
      'item_id': itemId,
      'claimant_id': user.id,
      'claimant_name': claimantName,
      'evidence': evidence,
    });
  }

  static Future<String?> getUserClaimStatus(String itemId) async {
    final user = currentUser;
    if (user == null || !SupabaseConfig.isInitialized) return null;
    try {
      final res = await _client
          .from('claims')
          .select('status')
          .eq('item_id', itemId)
          .eq('claimant_id', user.id)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      return res?['status']?.toString();
    } catch (e) {
      debugPrint('Error checking user claim status: $e');
      return null;
    }
  }

  static Future<bool> hasUserClaimedItem(String itemId) async {
    final status = await getUserClaimStatus(itemId);
    return status != null;
  }

  static Future<void> reportItem({
    required String itemId,
    required String reason,
    String? details,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw Exception('Harus masuk terlebih dahulu untuk melaporkan postingan.');
    }
    await _client.from('content_reports').insert({
      'item_id': itemId,
      'reporter_id': user.id,
      'reason': reason,
      'details': (details ?? '').trim().isNotEmpty ? details!.trim() : null,
    });
  }

  static Future<Set<String>> fetchReportedItemIds() async {
    final user = currentUser;
    if (user == null || !SupabaseConfig.isInitialized) return {};
    try {
      final res = await _client
          .from('content_reports')
          .select('item_id')
          .eq('reporter_id', user.id);
      return List<Map<String, dynamic>>.from(res)
          .map((m) => m['item_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();
    } catch (e) {
      debugPrint('Error fetching reported item ids: $e');
      return {};
    }
  }

  static Future<void> blockUser(String blockedUserId) async {
    final user = currentUser;
    if (user == null) {
      throw Exception('Harus masuk terlebih dahulu untuk memblokir pengguna.');
    }
    if (user.id == blockedUserId) {
      throw Exception('Tidak dapat memblokir akun sendiri.');
    }
    await _client.from('blocked_users').upsert(
      {
        'blocker_id': user.id,
        'blocked_user_id': blockedUserId,
      },
      onConflict: 'blocker_id,blocked_user_id',
    );
  }

  static Future<void> unblockUser(String blockedUserId) async {
    final user = currentUser;
    if (user == null) {
      throw Exception('Harus masuk terlebih dahulu.');
    }
    await _client
        .from('blocked_users')
        .delete()
        .eq('blocker_id', user.id)
        .eq('blocked_user_id', blockedUserId);
  }

  static Future<Set<String>> fetchBlockedUserIds() async {
    final user = currentUser;
    if (user == null || !SupabaseConfig.isInitialized) return {};
    try {
      final res = await _client
          .from('blocked_users')
          .select('blocked_user_id')
          .eq('blocker_id', user.id);
      return List<Map<String, dynamic>>.from(res)
          .map((m) => m['blocked_user_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();
    } catch (e) {
      debugPrint('Error fetching blocked user ids: $e');
      return {};
    }
  }

  static Future<List<Map<String, String>>> fetchBlockedUsers() async {
    final ids = await fetchBlockedUserIds();
    if (ids.isEmpty) return [];

    try {
      final profiles = await _client
          .from('profiles')
          .select('id, full_name')
          .inFilter('id', ids.toList());
      final nameById = <String, String>{};
      for (final row in List<Map<String, dynamic>>.from(profiles)) {
        final id = row['id']?.toString() ?? '';
        final name = (row['full_name'] as String?)?.trim() ?? '';
        if (id.isNotEmpty) {
          nameById[id] = name.isNotEmpty ? name : 'Pengguna Findr';
        }
      }
      return ids
          .map((id) => {'id': id, 'name': nameById[id] ?? 'Pengguna Findr'})
          .toList();
    } catch (e) {
      debugPrint('Error fetching blocked user profiles: $e');
      return ids.map((id) => {'id': id, 'name': 'Pengguna Findr'}).toList();
    }
  }
}
