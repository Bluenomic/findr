import 'package:flutter/material.dart';

class AppColors {
  static const green = Color(0xFF176B46);
  static const buttonGreen = Color(0xFF356D50);
  static const darkGreen = Color(0xFF19382F);
  static const ink = Color(0xFF173D30);
  static const muted = Color(0xFF718078);
  static const cream = Color(0xFFF5F7F2);
  static const lime = Color(0xFFE1F3B5);
  static const badgeBg = Color(0xFFE8EEE4);
  static const divider = Color(0xFFE3E9DF);
  static const lostBadge = Color(0xFF995126);
  static const danger = Color(0xFFAE4439);
  static const dangerBg = Color(0xFFFDECEB);
  static const photoBg = Color(0xFFEAEDE7);
}

class Item {
  final String? id;
  final String title;
  final String category;
  final String location;
  final bool found;
  final String photo;
  final String description;
  final String city;
  final String status;
  final String? reporterId;
  final String? reporterName;
  final String? reporterPhone;
  final DateTime? createdAt;

  const Item({
    this.id,
    required this.title,
    required this.category,
    required this.location,
    required this.found,
    required this.photo,
    required this.description,
    this.city = 'Kota Balikpapan',
    this.status = 'aktif',
    this.reporterId,
    this.reporterName,
    this.reporterPhone,
    this.createdAt,
  });

  bool get isActive => status.toLowerCase() == 'aktif';

  Item copyWith({
    String? status,
    String? reporterPhone,
  }) {
    return Item(
      id: id,
      title: title,
      category: category,
      location: location,
      found: found,
      photo: photo,
      description: description,
      city: city,
      status: status ?? this.status,
      reporterId: reporterId,
      reporterName: reporterName,
      reporterPhone: reporterPhone ?? this.reporterPhone,
      createdAt: createdAt,
    );
  }

  factory Item.fromMap(Map<String, dynamic> map) {
    return Item(
      id: map['id']?.toString(),
      title: map['title'] as String? ?? '',
      category: map['category'] as String? ?? 'Lainnya',
      location: map['location'] as String? ?? '',
      found: (map['is_found'] as bool?) ?? true,
      photo: (map['photo_url'] as String?) ?? '',
      description: map['description'] as String? ?? '',
      city: map['city'] as String? ?? 'Kota Balikpapan',
      status: map['status'] as String? ?? 'aktif',
      reporterId: map['reporter_id']?.toString(),
      reporterName: map['reporter_name'] as String?,
      reporterPhone: map['reporter_phone'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'category': category,
      'location': location,
      'is_found': found,
      'photo_url': photo,
      'description': description,
      'city': city,
      'status': status,
      if (reporterId != null) 'reporter_id': reporterId,
      if (reporterName != null) 'reporter_name': reporterName,
      if (reporterPhone != null) 'reporter_phone': reporterPhone,
    };
  }
}

class ClaimItem {
  final String id;
  final String itemId;
  final String? claimantId;
  final String claimantName;
  final String evidence;
  final String status;
  final DateTime? createdAt;
  final Item? item;

  const ClaimItem({
    required this.id,
    required this.itemId,
    this.claimantId,
    this.claimantName = 'Pengguna Findr',
    required this.evidence,
    this.status = 'menunggu',
    this.createdAt,
    this.item,
  });

  ClaimItem copyWith({String? status}) {
    return ClaimItem(
      id: id,
      itemId: itemId,
      claimantId: claimantId,
      claimantName: claimantName,
      evidence: evidence,
      status: status ?? this.status,
      createdAt: createdAt,
      item: item,
    );
  }

  factory ClaimItem.fromMap(Map<String, dynamic> map) {
    return ClaimItem(
      id: map['id']?.toString() ?? '',
      itemId: map['item_id']?.toString() ?? '',
      claimantId: map['claimant_id']?.toString(),
      claimantName: (map['claimant_name'] as String?)?.trim().isNotEmpty == true
          ? (map['claimant_name'] as String).trim()
          : 'Pengguna Findr',
      evidence: map['evidence'] as String? ?? '',
      status: map['status'] as String? ?? 'menunggu',
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
      item: map['items'] != null
          ? Item.fromMap(Map<String, dynamic>.from(map['items']))
          : null,
    );
  }
}

final ValueNotifier<bool> isSignedInNotifier = ValueNotifier<bool>(false);
