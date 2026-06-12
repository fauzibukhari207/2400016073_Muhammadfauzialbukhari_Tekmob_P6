import 'package:flutter/material.dart';
import 'dart:io';
import 'package:intl/intl.dart';
import '../services/camera_service.dart';
import '../services/location_service.dart';
import '../services/database_helper.dart';
import '../models/report_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  final CameraService _cameraService = CameraService();
  final LocationService _locationService = LocationService.instance;

  File? _imageFile;
  Map<String, dynamic>? _location;
  bool _isLoading = false;
  bool _isGettingLocation = false;
  int _currentStep = 0;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    try {
      final hasPermission = await _cameraService.requestCameraPermission();
      if (!hasPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Izin kamera diperlukan untuk mengambil foto'),
              backgroundColor: Color(0xFF8D6E63),
            ),
          );
        }
        return;
      }

      final File? photo = await _cameraService.takePicture();
      if (photo != null) {
        setState(() {
          _imageFile = photo;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error mengambil foto: $e'),
            backgroundColor: const Color(0xFF8D6E63),
          ),
        );
      }
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isGettingLocation = true;
    });

    try {
      final location = await _locationService.getCurrentLocationWithAddress();
      if (location != null) {
        setState(() {
          _location = location;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('📍 Lokasi dan alamat berhasil didapatkan!'),
              backgroundColor: Color(0xFF8D6E63),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFF8D6E63),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      setState(() {
        _isGettingLocation = false;
      });
    }
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan ambil foto terlebih dahulu'),
          backgroundColor: Color(0xFF8D6E63),
        ),
      );
      return;
    }

    if (_location == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan dapatkan lokasi terlebih dahulu'),
          backgroundColor: Color(0xFF8D6E63),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final report = ReportModel(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        imagePath: _imageFile!.path,
        latitude: _location!['latitude'],
        longitude: _location!['longitude'],
        address: _location!['address'] ?? '',
        createdAt: DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now()),
      );

      await DatabaseHelper.instance.insertReport(report);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Laporan berhasil disimpan!'),
            backgroundColor: Color(0xFF8D6E63),
            duration: Duration(seconds: 2),
          ),
        );

        _titleController.clear();
        _descriptionController.clear();
        setState(() {
          _imageFile = null;
          _location = null;
          _currentStep = 0;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error menyimpan laporan: $e'),
            backgroundColor: const Color(0xFF8D6E63),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Buat Laporan Baru',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontSize: 20,
          ),
        ),
        backgroundColor: const Color(0xFF795548),
        elevation: 0,
        centerTitle: true,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            child: IconButton(
              icon: const Icon(Icons.history_rounded, color: Colors.white),
              onPressed: () {
                Navigator.pushNamed(context, '/history');
              },
              tooltip: 'Riwayat Laporan',
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFF8F5),  // Warna atas
              Color(0xFFFBE9E7),  // Warna tengah
              Color(0xFFFFF3E0),  // Warna bawah
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Progress Indicator
                  _buildProgressIndicator(),
                  const SizedBox(height: 28),

                  // Step Content
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _getCurrentStepWidget(),
                  ),

                  const SizedBox(height: 28),

                  // Navigation Buttons
                  _buildNavigationButtons(),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8D6E63).withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildProgressStep(0, 'Detail', Icons.article_outlined),
          Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              color: _currentStep > 0 ? const Color(0xFF8D6E63) : Colors.grey.shade300,
            ),
          ),
          _buildProgressStep(1, 'Foto', Icons.camera_alt_outlined),
          Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              color: _currentStep > 1 ? const Color(0xFF8D6E63) : Colors.grey.shade300,
            ),
          ),
          _buildProgressStep(2, 'Lokasi', Icons.location_on_outlined),
        ],
      ),
    );
  }

  Widget _buildProgressStep(int step, String label, IconData icon) {
    final isActive = _currentStep == step;
    final isCompleted = _currentStep > step;

    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive || isCompleted ? const Color(0xFF8D6E63) : Colors.grey.shade300,
          ),
          child: Icon(
            isCompleted ? Icons.check : icon,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            color: isActive ? const Color(0xFF8D6E63) : Colors.grey.shade500,
          ),
        ),
      ],
    );
  }

  Widget _getCurrentStepWidget() {
    switch (_currentStep) {
      case 0:
        return _buildDetailCard();
      case 1:
        return _buildPhotoCard();
      case 2:
        return _buildLocationCard();
      default:
        return _buildDetailCard();
    }
  }

  Widget _buildDetailCard() {
    return Container(
      key: const ValueKey(0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8D6E63).withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.article_rounded,
                    color: Color(0xFF8D6E63),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                const Text(
                  'Detail Laporan',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF5D4037),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Judul Laporan',
                hintText: 'Masukkan judul laporan',
                labelStyle: const TextStyle(color: Color(0xFF8D6E63), fontSize: 14),
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                prefixIcon: const Icon(Icons.title, color: Color(0xFF8D6E63), size: 20),
                filled: true,
                fillColor: const Color(0xFFFFF3E0),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF8D6E63), width: 2),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) return 'Judul tidak boleh kosong';
                if (value.trim().length < 5) return 'Judul minimal 5 karakter';
                return null;
              },
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _descriptionController,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: 'Deskripsi Kejadian',
                hintText: 'Jelaskan detail kejadian secara lengkap',
                labelStyle: const TextStyle(color: Color(0xFF8D6E63), fontSize: 14),
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                alignLabelWithHint: true,
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 70),
                  child: Icon(Icons.description, color: Color(0xFF8D6E63), size: 20),
                ),
                filled: true,
                fillColor: const Color(0xFFFFF3E0),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF8D6E63), width: 2),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) return 'Deskripsi tidak boleh kosong';
                if (value.trim().length < 10) return 'Deskripsi minimal 10 karakter';
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoCard() {
    return Container(
      key: const ValueKey(1),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8D6E63).withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    color: Color(0xFF8D6E63),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                const Text(
                  'Bukti Foto',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF5D4037),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  border: Border.all(
                    color: _imageFile != null ? const Color(0xFF8D6E63) : const Color(0xFFBCAAA4),
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: _imageFile != null
                    ? AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(
                        _imageFile!,
                        fit: BoxFit.contain,
                      ),
                      Positioned(
                        bottom: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF8D6E63),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.white, size: 14),
                              SizedBox(width: 4),
                              Text('Tersimpan', style: TextStyle(color: Colors.white, fontSize: 11)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                )
                    : const AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.camera_alt_outlined, size: 48, color: Color(0xFFBCAAA4)),
                        SizedBox(height: 12),
                        Text('Belum ada foto', style: TextStyle(color: Color(0xFFA1887F), fontSize: 14)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _takePicture,
                icon: const Icon(Icons.camera_alt, size: 20),
                label: const Text('Ambil Foto', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8D6E63),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationCard() {
    return Container(
      key: const ValueKey(2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8D6E63).withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.location_on_rounded,
                    color: Color(0xFF8D6E63),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                const Text(
                  'Lokasi GPS',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF5D4037),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _location != null ? const Color(0xFF8D6E63) : const Color(0xFFBCAAA4),
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    _location != null ? Icons.gps_fixed_rounded : Icons.gps_off_rounded,
                    size: 56,
                    color: _location != null ? const Color(0xFF8D6E63) : const Color(0xFFBCAAA4),
                  ),
                  const SizedBox(height: 16),
                  if (_location != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Latitude:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF5D4037))),
                              Text(_location!['latitude']!.toStringAsFixed(6),
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF8D6E63), fontSize: 13)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Longitude:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF5D4037))),
                              Text(_location!['longitude']!.toStringAsFixed(6),
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF8D6E63), fontSize: 13)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.home_outlined, size: 16, color: Color(0xFF8D6E63)),
                              SizedBox(width: 6),
                              Text('Alamat Lengkap:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF8D6E63))),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _location!['address'] ?? 'Alamat tidak tersedia',
                            style: const TextStyle(fontSize: 12, height: 1.4, color: Color(0xFF5D4037)),
                          ),
                        ],
                      ),
                    ),
                  ] else
                    const Text(
                      'Klik tombol di bawah untuk mendapatkan lokasi',
                      style: TextStyle(color: Color(0xFFA1887F), fontSize: 14),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isGettingLocation ? null : _getCurrentLocation,
                icon: _isGettingLocation
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.my_location, size: 20),
                label: Text(
                  _isGettingLocation ? 'Mendapatkan Lokasi...' : '📍 Dapatkan Lokasi',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8D6E63),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationButtons() {
    return Row(
      children: [
        if (_currentStep > 0)
          Expanded(
            child: OutlinedButton(
              onPressed: () => setState(() => _currentStep--),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF8D6E63),
                side: const BorderSide(color: Color(0xFF8D6E63), width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.arrow_back_ios_new, size: 16),
                  SizedBox(width: 8),
                  Text('Kembali', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        if (_currentStep > 0) const SizedBox(width: 14),
        Expanded(
          child: ElevatedButton(
            onPressed: () {
              if (_currentStep == 0 && _formKey.currentState!.validate()) {
                setState(() => _currentStep++);
              } else if (_currentStep == 1) {
                if (_imageFile == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Silakan ambil foto terlebih dahulu'), backgroundColor: Color(0xFF8D6E63)),
                  );
                } else {
                  setState(() => _currentStep++);
                }
              } else if (_currentStep == 2) {
                if (_location == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Silakan dapatkan lokasi terlebih dahulu'), backgroundColor: Color(0xFF8D6E63)),
                  );
                } else {
                  _submitReport();
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _currentStep == 2 ? const Color(0xFF6D4C41) : const Color(0xFF8D6E63),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _currentStep == 0 ? 'Selanjutnya' : (_currentStep == 1 ? 'Selanjutnya' : 'Kirim Laporan'),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Icon(_currentStep == 2 ? Icons.send : Icons.arrow_forward_ios, size: 16, color: Colors.white),
              ],
            ),
          ),
        ),
      ],
    );
  }
}