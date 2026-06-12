import 'package:flutter/material.dart';
import 'dart:io';
import '../services/database_helper.dart';
import '../models/report_model.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<ReportModel> _reports = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    setState(() => _isLoading = true);
    try {
      final reports = await DatabaseHelper.instance.getAllReports();
      if (mounted) setState(() {
        _reports = reports;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteReport(int id) async {
    try {
      await DatabaseHelper.instance.deleteReport(id);
      await _loadReports();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🗑️ Laporan berhasil dihapus'),
            backgroundColor: Color(0xFF8D6E63),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: const Color(0xFF8D6E63)),
        );
      }
    }
  }

  void _showDeleteDialog(int id, String title) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFBF360C), size: 28),
            SizedBox(width: 12),
            Text('Hapus Laporan', style: TextStyle(color: Color(0xFF5D4037), fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Apakah Anda yakin ingin menghapus laporan:', style: TextStyle(color: Color(0xFF5D4037))),
            const SizedBox(height: 8),
            Text('"$title"', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF8D6E63), fontSize: 16)),
            const SizedBox(height: 12),
            const Text('Data yang dihapus tidak dapat dikembalikan.', style: TextStyle(fontSize: 12, color: Color(0xFFA1887F))),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: Color(0xFF8D6E63), fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteReport(id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8D6E63),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Riwayat Laporan',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 20),
        ),
        backgroundColor: const Color(0xFF795548),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_reports.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(right: 8),
              child: IconButton(
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                onPressed: _loadReports,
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
        child: _isLoading
            ? const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Color(0xFF8D6E63)),
              SizedBox(height: 16),
              Text('Memuat laporan...', style: TextStyle(color: Color(0xFF8D6E63), fontSize: 14)),
            ],
          ),
        )
            : _reports.isEmpty
            ? _buildEmptyState()
            : RefreshIndicator(
          onRefresh: _loadReports,
          color: const Color(0xFF8D6E63),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: _reports.length,
            itemBuilder: (context, index) => _buildReportCard(_reports[index]),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF8D6E63).withOpacity(0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.inbox_outlined, size: 80, color: Color(0xFFBCAAA4)),
          ),
          const SizedBox(height: 28),
          const Text('Belum Ada Laporan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF5D4037))),
          const SizedBox(height: 8),
          const Text('Laporan yang Anda buat akan muncul di sini', style: TextStyle(color: Color(0xFFA1887F), fontSize: 14)),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('Buat Laporan Baru', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8D6E63),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCard(ReportModel report) {
    final imageFile = File(report.imagePath);
    final imageExists = imageFile.existsSync();

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8D6E63).withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image Section
          ClipRRect(
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
            child: imageExists
                ? Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.file(
                    imageFile,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => _buildImageError(),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8D6E63).withOpacity(0.9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.access_time_rounded, size: 12, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(report.createdAt, style: const TextStyle(color: Colors.white, fontSize: 10)),
                      ],
                    ),
                  ),
                ),
              ],
            )
                : AspectRatio(
              aspectRatio: 16 / 9,
              child: _buildImageError(),
            ),
          ),

          // Content Section
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title & Delete Button
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        report.title,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF5D4037)),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: IconButton(
                        onPressed: () => _showDeleteDialog(report.id!, report.title),
                        icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFF8D6E63), size: 20),
                        padding: const EdgeInsets.all(8),
                        constraints: const BoxConstraints(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Description
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    report.description,
                    style: const TextStyle(color: Color(0xFF5D4037), height: 1.5, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 14),

                // Location Info
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBE9E7),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.gps_fixed_rounded, color: Color(0xFF8D6E63), size: 16),
                          SizedBox(width: 6),
                          Text('Koordinat GPS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF8D6E63))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.only(left: 22),
                        child: Text(
                          'Lat: ${report.latitude.toStringAsFixed(6)}',
                          style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: Color(0xFF5D4037)),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 22),
                        child: Text(
                          'Long: ${report.longitude.toStringAsFixed(6)}',
                          style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: Color(0xFF5D4037)),
                        ),
                      ),
                      if (report.address.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        const Row(
                          children: [
                            Icon(Icons.home_outlined, color: Color(0xFF8D6E63), size: 16),
                            SizedBox(width: 6),
                            Text('Alamat', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF8D6E63))),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.only(left: 22),
                          child: Text(
                            report.address,
                            style: const TextStyle(fontSize: 12, color: Color(0xFF5D4037), height: 1.4),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageError() {
    return Container(
      width: double.infinity,
      color: const Color(0xFFFFF3E0),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.broken_image_rounded, size: 48, color: Color(0xFFBCAAA4)),
            SizedBox(height: 8),
            Text('Gambar tidak tersedia', style: TextStyle(color: Color(0xFFA1887F), fontSize: 13)),
          ],
        ),
      ),
    );
  }
}