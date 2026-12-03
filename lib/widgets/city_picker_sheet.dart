import 'package:flutter/material.dart';
import '../data/indonesia_cities.dart';
import '../models/sample_data.dart';

Future<String?> showCityPickerSheet({
  required BuildContext context,
  required String selectedCity,
  bool includeAllOption = false,
  String title = 'Pilih Kabupaten / Kota',
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _CityPickerSheetContent(
      selectedCity: selectedCity,
      includeAllOption: includeAllOption,
      title: title,
    ),
  );
}

class _CityPickerSheetContent extends StatefulWidget {
  final String selectedCity;
  final bool includeAllOption;
  final String title;

  const _CityPickerSheetContent({
    required this.selectedCity,
    required this.includeAllOption,
    required this.title,
  });

  @override
  State<_CityPickerSheetContent> createState() => _CityPickerSheetContentState();
}

class _CityPickerSheetContentState extends State<_CityPickerSheetContent> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? indonesiaCities
        : indonesiaCities.where((c) {
            return c.name.toLowerCase().contains(q) ||
                c.province.toLowerCase().contains(q);
          }).toList();

    final showAllItem = widget.includeAllOption &&
        (q.isEmpty || allCitiesLabel.toLowerCase().contains(q));

    final totalCount = filtered.length + (showAllItem ? 1 : 0);

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.94,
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
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Pilih dari 514 Kabupaten/Kota di Indonesia',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: AppColors.muted),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: TextField(
                  controller: _searchController,
                  autofocus: false,
                  onChanged: (val) => setState(() => _query = val),
                  decoration: InputDecoration(
                    hintText: 'Cari kota atau provinsi…',
                    hintStyle: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.muted,
                      size: 22,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.cream,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE2E7DE)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE2E7DE)),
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
              ),
              const Divider(color: AppColors.divider, height: 1),
              Expanded(
                child: totalCount == 0
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Kota atau provinsi tidak ditemukan.\nCoba kata kunci lain.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.muted, fontSize: 14),
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: totalCount,
                        separatorBuilder: (_, _) => const Divider(
                          color: AppColors.cream,
                          height: 1,
                          indent: 20,
                          endIndent: 20,
                        ),
                        itemBuilder: (context, index) {
                          if (showAllItem && index == 0) {
                            final isSelected =
                                widget.selectedCity == allCitiesLabel;
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 2,
                              ),
                              leading: const Icon(
                                Icons.public_rounded,
                                color: AppColors.green,
                                size: 22,
                              ),
                              title: Text(
                                allCitiesLabel,
                                style: TextStyle(
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: isSelected
                                      ? AppColors.green
                                      : AppColors.ink,
                                ),
                              ),
                              subtitle: const Text(
                                'Tampilkan laporan dari seluruh Indonesia',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                              trailing: isSelected
                                  ? const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.green,
                                      size: 20,
                                    )
                                  : null,
                              onTap: () =>
                                  Navigator.of(context).pop(allCitiesLabel),
                            );
                          }

                          final city = filtered[showAllItem ? index - 1 : index];
                          final isSelected =
                              matchesCityFilter(city.name, widget.selectedCity) &&
                                  widget.selectedCity != allCitiesLabel;

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 2,
                            ),
                            title: Text(
                              city.name,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isSelected
                                    ? AppColors.green
                                    : AppColors.ink,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              city.province,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.green,
                                    size: 20,
                                  )
                                : null,
                            onTap: () => Navigator.of(context).pop(city.name),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
