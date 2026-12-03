import 'package:flutter/material.dart';
import '../config/supabase_config.dart';
import '../data/app_categories.dart';
import '../data/indonesia_cities.dart';
import '../models/sample_data.dart';
import '../services/supabase_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_widgets.dart';
import '../widgets/city_picker_sheet.dart';
import '../widgets/filter_bottom_sheet.dart';
import 'detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  HomeFilterState _filterState = const HomeFilterState(city: allCitiesLabel);
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  List<Item> _remoteItems = [];
  Set<String> _blockedUserIds = {};
  Set<String> _reportedItemIds = {};
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    isSignedInNotifier.addListener(_onAuthChanged);
    fetchItems();
  }

  void _onAuthChanged() {
    fetchItems();
  }

  Future<void> fetchItems() async {
    if (!SupabaseConfig.isInitialized) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait([
        SupabaseService.fetchItems(),
        SupabaseService.fetchBlockedUserIds(),
        SupabaseService.fetchReportedItemIds(),
      ]);
      final data = results[0] as List<Map<String, dynamic>>;
      final blockedIds = results[1] as Set<String>;
      final reportedIds = results[2] as Set<String>;

      if (mounted) {
        setState(() {
          _remoteItems = data.map((m) => Item.fromMap(m)).toList();
          _blockedUserIds = blockedIds;
          _reportedItemIds = reportedIds;
        });
      }
    } catch (e) {
      debugPrint('Error fetching items: $e');
      if (mounted) {
        setState(() {
          _errorMessage = formatErrorMessage(e);
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openCityPicker() async {
    final picked = await showCityPickerSheet(
      context: context,
      selectedCity: _filterState.city,
      includeAllOption: true,
      title: 'Pilih Lokasi',
    );
    if (picked != null && mounted) {
      setState(() {
        _filterState = _filterState.copyWith(city: picked);
      });
    }
  }

  Future<void> _openFilterSheet() async {
    final result = await showFilterBottomSheet(
      context: context,
      initialFilter: _filterState,
    );
    if (result != null && mounted) {
      setState(() {
        _filterState = result;
      });
    }
  }

  @override
  void dispose() {
    isSignedInNotifier.removeListener(_onAuthChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = _remoteItems.where((item) {
      if (item.id != null && _reportedItemIds.contains(item.id)) {
        return false;
      }
      if (item.reporterId != null && _blockedUserIds.contains(item.reporterId)) {
        return false;
      }
      final matchCity = matchesCityFilter(item.city, _filterState.city);
      final matchType = _filterState.type == 'Semua' ||
          (_filterState.type == 'Ditemukan' && item.found) ||
          (_filterState.type == 'Hilang' && !item.found);
      final matchCategory = _filterState.categories.isEmpty ||
          _filterState.categories.contains(normalizeCategory(item.category));
      final query = _searchQuery.trim().toLowerCase();
      final matchQuery = query.isEmpty ||
          '${item.title} ${item.description} ${item.location} ${item.city} ${item.category}'
              .toLowerCase()
              .contains(query);
      return matchCity && matchType && matchCategory && matchQuery;
    }).toList();

    filteredItems.sort((a, b) {
      final timeA = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final timeB = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return _filterState.newestFirst
          ? timeB.compareTo(timeA)
          : timeA.compareTo(timeB);
    });

    final activeCount = _filterState.activeFilterCount;
    final sectionTitle = _filterState.city == allCitiesLabel
        ? 'Temukan barang'
        : 'Temukan di ${_filterState.city}';
    final sectionSubtitle = _filterState.city == allCitiesLabel
        ? 'Barang hilang dan ditemukan dari berbagai kota'
        : 'Barang hilang dan ditemukan di ${_filterState.city}';

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: fetchItems,
          color: AppColors.green,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Top Bar
                const Padding(
                  padding: EdgeInsets.fromLTRB(22, 16, 22, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          'findr',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: AppColors.green,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Filter & Search Controls
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Lokasi Picker Button
                      InkWell(
                        onTap: _openCityPicker,
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                color: AppColors.green,
                                size: 18,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Lokasi: ${_filterState.city}',
                                  style: const TextStyle(
                                    color: AppColors.green,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 2),
                              const Icon(
                                Icons.arrow_drop_down_rounded,
                                color: AppColors.green,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Search Field + Filter Button (ala Online Shop)
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (val) {
                                setState(() {
                                  _searchQuery = val;
                                });
                              },
                              decoration: InputDecoration(
                                hintText: 'Cari barang, kategori, lokasi…',
                                hintStyle: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 14,
                                ),
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  color: AppColors.muted,
                                  size: 22,
                                ),
                                suffixIcon: _searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(
                                          Icons.clear_rounded,
                                          size: 18,
                                        ),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {
                                            _searchQuery = '';
                                          });
                                        },
                                      )
                                    : null,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFE2E7DE),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFE2E7DE),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                    color: AppColors.green,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Material(
                            color: activeCount > 0 ? AppColors.green : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: _openFilterSheet,
                              child: Container(
                                height: 50,
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: activeCount > 0
                                        ? AppColors.green
                                        : const Color(0xFFE2E7DE),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.tune_rounded,
                                      size: 20,
                                      color: activeCount > 0
                                          ? Colors.white
                                          : AppColors.ink,
                                    ),
                                    if (activeCount > 0) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.lime,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '$activeCount',
                                          style: const TextStyle(
                                            color: AppColors.green,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Quick Filter Chips (Semua, Hilang, Ditemukan)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: ['Semua', 'Hilang', 'Ditemukan'].map((label) {
                            final isSelected = _filterState.type == label;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                selected: isSelected,
                                label: Text(label),
                                labelStyle: TextStyle(
                                  color: isSelected ? Colors.white : AppColors.ink,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  fontSize: 13,
                                ),
                                selectedColor: AppColors.green,
                                backgroundColor: Colors.white,
                                checkmarkColor: Colors.white,
                                side: BorderSide(
                                  color: isSelected
                                      ? AppColors.green
                                      : const Color(0xFFE0E5DC),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                onSelected: (_) {
                                  setState(() {
                                    _filterState =
                                        _filterState.copyWith(type: label);
                                  });
                                },
                              ),
                            );
                          }).toList(),
                        ),
                      ),

                      // Active Category / Sort Chips
                      if (_filterState.categories.isNotEmpty ||
                          !_filterState.newestFirst) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            ..._filterState.categories.map(
                              (cat) => InputChip(
                                label: Text(
                                  cat,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.green,
                                  ),
                                ),
                                backgroundColor: AppColors.lime,
                                deleteIconColor: AppColors.green,
                                side: BorderSide.none,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                onDeleted: () {
                                  final next = Set<String>.from(
                                    _filterState.categories,
                                  )..remove(cat);
                                  setState(() {
                                    _filterState =
                                        _filterState.copyWith(categories: next);
                                  });
                                },
                              ),
                            ),
                            if (!_filterState.newestFirst)
                              InputChip(
                                label: const Text(
                                  'Urut: Terlama',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.green,
                                  ),
                                ),
                                backgroundColor: AppColors.lime,
                                deleteIconColor: AppColors.green,
                                side: BorderSide.none,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                onDeleted: () {
                                  setState(() {
                                    _filterState = _filterState.copyWith(
                                      newestFirst: true,
                                    );
                                  });
                                },
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 14),
                const Divider(color: AppColors.divider, height: 1),
                const SizedBox(height: 16),

                // Section Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sectionTitle,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        sectionSubtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Grid / List of Feed Cards
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: _isLoading
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: CircularProgressIndicator(color: AppColors.green),
                          ),
                        )
                      : _errorMessage != null
                          ? ErrorRetryState(
                              message: _errorMessage!,
                              onRetry: fetchItems,
                            )
                          : filteredItems.isEmpty
                              ? AppPanel(
                                  child: Column(
                                    children: [
                                      const Icon(
                                        Icons.search_off_rounded,
                                        size: 40,
                                        color: AppColors.green,
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Belum ada yang cocok',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        _filterState.city == allCitiesLabel
                                            ? 'Belum ada barang yang cocok dengan pencarian atau filter saat ini.'
                                            : 'Belum ada barang yang cocok di ${_filterState.city}. Coba ubah kata kunci, filter, atau pilih Semua Kota.',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 13,
                                          height: 1.4,
                                        ),
                                      ),
                                      if (activeCount > 0 ||
                                          _searchQuery.isNotEmpty) ...[
                                        const SizedBox(height: 14),
                                        TextButton(
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() {
                                              _searchQuery = '';
                                              _filterState = const HomeFilterState(
                                                city: allCitiesLabel,
                                              );
                                            });
                                          },
                                          child: const Text(
                                            'Reset semua filter',
                                            style: TextStyle(
                                              color: AppColors.green,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                )
                              : _buildFeedRows(context, filteredItems),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedRows(BuildContext context, List<Item> items) {
    final currentUserId = SupabaseService.currentUser?.id;
    final List<Widget> rowWidgets = [];
    for (int i = 0; i < items.length; i += 2) {
      final firstItem = items[i];
      final hasSecond = i + 1 < items.length;
      final secondItem = hasSecond ? items[i + 1] : null;

      final isFirstOwn =
          currentUserId != null && firstItem.reporterId == currentUserId;
      final isSecondOwn = secondItem != null &&
          currentUserId != null &&
          secondItem.reporterId == currentUserId;

      rowWidgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ItemFeedCard(
                  item: firstItem,
                  onTap: () {
                    Navigator.of(context)
                        .push(
                          MaterialPageRoute(
                            builder: (_) => DetailPage(
                              item: firstItem,
                              isOwn: isFirstOwn,
                              origin: 'home',
                            ),
                          ),
                        )
                        .then((_) => fetchItems());
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: secondItem != null
                    ? ItemFeedCard(
                        item: secondItem,
                        onTap: () {
                          Navigator.of(context)
                              .push(
                                MaterialPageRoute(
                                  builder: (_) => DetailPage(
                                    item: secondItem,
                                    isOwn: isSecondOwn,
                                    origin: 'home',
                                  ),
                                ),
                              )
                              .then((_) => fetchItems());
                        },
                      )
                    : const SizedBox(),
              ),
            ],
          ),
        ),
      );
    }

    return Column(children: rowWidgets);
  }
}
