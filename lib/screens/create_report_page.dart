import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../config/supabase_config.dart';
import '../data/app_categories.dart';
import '../data/indonesia_cities.dart';
import '../models/sample_data.dart';
import '../services/supabase_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_widgets.dart';
import '../widgets/city_picker_sheet.dart';

class CreateReportPage extends StatefulWidget {
  const CreateReportPage({super.key});

  @override
  State<CreateReportPage> createState() => _CreateReportPageState();
}

class _CreateReportPageState extends State<CreateReportPage> {
  String _type = 'Hilang'; // 'Hilang' or 'Ditemukan'
  String _category = appCategories.first.name;
  String _selectedCity = defaultReportCity;
  File? _selectedImage;
  bool _isSubmitting = false;

  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(String label, String hint, {bool alignTop = false}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.muted),
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
      alignLabelWithHint: alignTop,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
        borderSide: const BorderSide(color: AppColors.green, width: 2),
      ),
    );
  }

  Future<void> _pickCity() async {
    final picked = await showCityPickerSheet(
      context: context,
      selectedCity: _selectedCity,
      includeAllOption: false,
      title: 'Pilih Kabupaten / Kota',
    );
    if (picked != null && mounted) {
      setState(() => _selectedCity = picked);
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: AppColors.green),
              title: const Text('Ambil foto dengan kamera'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: AppColors.green),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;
    try {
      final picked = await picker.pickImage(source: source, imageQuality: 85);
      if (picked != null) {
        setState(() {
          _selectedImage = File(picked.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memilih gambar: ${formatErrorMessage(e)}')),
        );
      }
    }
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    final location = _locationController.text.trim();
    final description = _descriptionController.text.trim();

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama barang wajib diisi.')),
      );
      return;
    }

    if (location.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lokasi detail barang wajib diisi.')),
      );
      return;
    }

    if (description.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Deskripsi barang wajib diisi.')),
      );
      return;
    }

    if (!SupabaseService.isAuthenticated) {
      showAppNoticeDialog(
        context: context,
        message: 'Kamu harus masuk terlebih dahulu untuk membuat laporan.',
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      String? photoUrl;
      if (_selectedImage != null && SupabaseConfig.isInitialized) {
        try {
          photoUrl = await SupabaseService.uploadPhoto(_selectedImage!);
        } catch (e) {
          throw Exception('Gagal mengunggah foto barang: ${formatErrorMessage(e)}');
        }
      }

      if (SupabaseConfig.isInitialized) {
        await SupabaseService.createItem(
          title: title,
          category: _category,
          city: _selectedCity,
          location: location,
          description: description,
          isFound: _type == 'Ditemukan',
          photoUrl: photoUrl,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan berhasil dikirim!')),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        showAppNoticeDialog(
          context: context,
          title: 'Gagal mengirim laporan',
          message: formatErrorMessage(e),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        title: const Text(
          'Buat laporan',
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppHeading(
                title: 'Ceritakan barangnya',
                subtitle: 'Detail yang jelas membantu orang mengenalinya.',
              ),
              const SizedBox(height: 18),

              // Type Selector Chips ('Barang Hilang', 'Barang Ditemukan')
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['Hilang', 'Ditemukan'].map((type) {
                    final isSelected = _type == type;
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: FilterChip(
                        selected: isSelected,
                        label: Text('Barang $type'),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : AppColors.ink,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          fontSize: 13,
                        ),
                        selectedColor: AppColors.green,
                        backgroundColor: Colors.white,
                        checkmarkColor: Colors.white,
                        side: BorderSide(
                          color: isSelected ? AppColors.green : const Color(0xFFD6DDD2),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        onSelected: (_) {
                          setState(() {
                            _type = type;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              // Upload Photo Placeholder
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Material(
                  color: const Color(0xFFE8EEE3),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: _pickImage,
                    child: _selectedImage != null
                        ? Stack(
                            alignment: Alignment.topRight,
                            children: [
                              Image.file(
                                _selectedImage!,
                                width: double.infinity,
                                height: 200,
                                fit: BoxFit.cover,
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8),
                                child: CircleAvatar(
                                  backgroundColor: Colors.black54,
                                  child: IconButton(
                                    icon: const Icon(Icons.close, color: Colors.white, size: 20),
                                    onPressed: () {
                                      setState(() {
                                        _selectedImage = null;
                                      });
                                    },
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Container(
                            padding: const EdgeInsets.symmetric(vertical: 28),
                            alignment: Alignment.center,
                            child: const Column(
                              children: [
                                Text(
                                  '+',
                                  style: TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.w300,
                                    color: AppColors.green,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Tambahkan foto barang',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: AppColors.ink,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Gunakan foto yang terang dan jelas',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title Field
              TextField(
                controller: _titleController,
                decoration: _inputDecoration('Nama barang', 'Contoh: Dompet kulit cokelat'),
              ),
              const SizedBox(height: 16),

              // Category Section (9 Kategori Lost & Found)
              const Text(
                'Kategori',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: appCategories.map((cat) {
                  final isSelected = _category == cat.name;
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
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 12.5,
                    ),
                    selectedColor: AppColors.green,
                    backgroundColor: Colors.white,
                    showCheckmark: false,
                    side: BorderSide(
                      color: isSelected ? AppColors.green : const Color(0xFFD6DDD2),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onSelected: (_) {
                      setState(() {
                        _category = cat.name;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Strict Searchable City Picker (tanpa teks bebas)
              const Text(
                'Kabupaten / Kota',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickCity,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                  decoration: BoxDecoration(
                    color: Colors.white,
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
                          _selectedCity,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Location Field
              TextField(
                controller: _locationController,
                decoration: _inputDecoration(
                  _type == 'Hilang' ? 'Lokasi terakhir terlihat' : 'Lokasi ditemukan',
                  'Contoh: Jalan Jenderal Sudirman / Lobby Kampus',
                ),
              ),
              const SizedBox(height: 16),

              // Description Field
              TextField(
                controller: _descriptionController,
                minLines: 4,
                maxLines: 6,
                decoration: _inputDecoration(
                  'Deskripsi',
                  'Warna, merek, dan ciri barang…',
                  alignTop: true,
                ),
              ),
              const SizedBox(height: 24),

              // Submit Button
              AppPrimaryButton(
                label: _isSubmitting ? 'Mengirim…' : 'Kirim laporan',
                onPressed: _isSubmitting ? () {} : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
