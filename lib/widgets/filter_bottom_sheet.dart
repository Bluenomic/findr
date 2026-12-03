import 'package:flutter/material.dart';
import '../data/app_categories.dart';
import '../data/indonesia_cities.dart';
import '../models/sample_data.dart';
import 'app_widgets.dart';
import 'city_picker_sheet.dart';

class HomeFilterState {
  final String city;
  final String type; // 'Semua', 'Hilang', 'Ditemukan'
  final Set<String> categories;
  final bool newestFirst;

  const HomeFilterState({
    this.city = allCitiesLabel,
    this.type = 'Semua',
    this.categories = const {},
    this.newestFirst = true,
  });

  int get activeFilterCount {
    int count = 0;
    if (city != allCitiesLabel) count++;
    if (type != 'Semua') count++;
    count += categories.length;
    if (!newestFirst) count++;
    return count;
  }

  HomeFilterState copyWith({
    String? city,
    String? type,
    Set<String>? categories,
    bool? newestFirst,
  }) {
    return HomeFilterState(
      city: city ?? this.city,
      type: type ?? this.type,
      categories: categories ?? this.categories,
      newestFirst: newestFirst ?? this.newestFirst,
    );
  }
}

Future<HomeFilterState?> showFilterBottomSheet({
  required BuildContext context,
  required HomeFilterState initialFilter,
}) {
  return showModalBottomSheet<HomeFilterState>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _FilterBottomSheetContent(initialFilter: initialFilter),
  );
}

class _FilterBottomSheetContent extends StatefulWidget {
  final HomeFilterState initialFilter;

  const _FilterBottomSheetContent({required this.initialFilter});

  @override
  State<_FilterBottomSheetContent> createState() =>
      _FilterBottomSheetContentState();
}

class _FilterBottomSheetContentState extends State<_FilterBottomSheetContent> {
  late String _city;
  late String _type;
  late Set<String> _categories;
  late bool _newestFirst;

  @override
  void initState() {
    super.initState();
    _city = widget.initialFilter.city;
    _type = widget.initialFilter.type;
    _categories = Set<String>.from(widget.initialFilter.categories);
    _newestFirst = widget.initialFilter.newestFirst;
  }

  void _resetAll() {
    setState(() {
      _city = allCitiesLabel;
      _type = 'Semua';
      _categories.clear();
      _newestFirst = true;
    });
  }

  Future<void> _pickCity() async {
    final picked = await showCityPickerSheet(
      context: context,
      selectedCity: _city,
      includeAllOption: true,
      title: 'Filter Lokasi',
    );
    if (picked != null && mounted) {
      setState(() => _city = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD6DDD2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 14, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Filter barang',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    TextButton(
                      onPressed: _resetAll,
                      child: const Text(
                        'Reset',
                        style: TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: AppColors.divider, height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                  children: [
                    // 1. Jenis Laporan
                    const Text(
                      'Jenis laporan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ['Semua', 'Hilang', 'Ditemukan'].map((label) {
                        final isSelected = _type == label;
                        return ChoiceChip(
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
                          backgroundColor: AppColors.cream,
                          showCheckmark: false,
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.green
                                : const Color(0xFFE0E5DC),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          onSelected: (_) => setState(() => _type = label),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // 2. Lokasi Kota
                    const Text(
                      'Kabupaten / Kota',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: _pickCity,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cream,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFD6DDD2)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: AppColors.green,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _city,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 3. Kategori (Multi-select)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Kategori barang',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        if (_categories.isNotEmpty)
                          Text(
                            '${_categories.length} dipilih',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.green,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: appCategories.map((cat) {
                        final isSelected = _categories.contains(cat.name);
                        return FilterChip(
                          selected: isSelected,
                          avatar: Icon(
                            cat.icon,
                            size: 16,
                            color: isSelected ? Colors.white : AppColors.green,
                          ),
                          label: Text(cat.name),
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : AppColors.ink,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontSize: 12.5,
                          ),
                          selectedColor: AppColors.green,
                          backgroundColor: AppColors.cream,
                          showCheckmark: false,
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.green
                                : const Color(0xFFE0E5DC),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _categories.add(cat.name);
                              } else {
                                _categories.remove(cat.name);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // 4. Urutkan
                    const Text(
                      'Urutkan berdasarkan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          selected: _newestFirst,
                          label: const Text('Terbaru'),
                          labelStyle: TextStyle(
                            color: _newestFirst ? Colors.white : AppColors.ink,
                            fontWeight: _newestFirst
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontSize: 13,
                          ),
                          selectedColor: AppColors.green,
                          backgroundColor: AppColors.cream,
                          showCheckmark: false,
                          side: BorderSide(
                            color: _newestFirst
                                ? AppColors.green
                                : const Color(0xFFE0E5DC),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          onSelected: (_) => setState(() => _newestFirst = true),
                        ),
                        ChoiceChip(
                          selected: !_newestFirst,
                          label: const Text('Terlama'),
                          labelStyle: TextStyle(
                            color: !_newestFirst ? Colors.white : AppColors.ink,
                            fontWeight: !_newestFirst
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontSize: 13,
                          ),
                          selectedColor: AppColors.green,
                          backgroundColor: AppColors.cream,
                          showCheckmark: false,
                          side: BorderSide(
                            color: !_newestFirst
                                ? AppColors.green
                                : const Color(0xFFE0E5DC),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          onSelected: (_) => setState(() => _newestFirst = false),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: AppColors.divider, width: 1),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: AppPrimaryButton(
                    label: 'Terapkan filter',
                    onPressed: () {
                      Navigator.of(context).pop(
                        HomeFilterState(
                          city: _city,
                          type: _type,
                          categories: Set<String>.from(_categories),
                          newestFirst: _newestFirst,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
