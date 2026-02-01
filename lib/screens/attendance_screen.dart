import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:intl/intl.dart';
import '../providers/attendance_provider.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({Key? key}) : super(key: key);

  @override
  _AttendanceScreenState createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  File? _capturedImage;
  bool _isTakingPhoto = false;
  bool _isLoadingLocation = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _showRetakeButton = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AttendanceProvider>(context, listen: false)
          .fetchAttendanceData();
    });
  }

  Future<void> _takePhoto() async {
    setState(() {
      _isTakingPhoto = true;
      _errorMessage = null;
    });

    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 85,
        maxWidth: 1280,
        maxHeight: 720,
      );

      if (photo != null && mounted) {
        setState(() {
          _capturedImage = File(photo.path);
          _isTakingPhoto = false;
          _showRetakeButton = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal mengambil foto: ${e.toString()}';
          _isTakingPhoto = false;
        });
      }
    }
  }

  void _retakePhoto() {
    setState(() {
      _capturedImage = null;
      _errorMessage = null;
      _showRetakeButton = false;
    });
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
      _errorMessage = null;
    });

    try {
      final attendanceProvider =
          Provider.of<AttendanceProvider>(context, listen: false);
      await attendanceProvider.getCurrentLocation();

      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal mendapatkan lokasi: ${e.toString()}';
          _isLoadingLocation = false;
        });
      }
    }
  }

Future<void> _submitCheckIn() async {
  if (_capturedImage == null) {
    setState(() {
      _errorMessage = 'Silakan ambil foto terlebih dahulu';
    });
    return;
  }

  final attendanceProvider =
      Provider.of<AttendanceProvider>(context, listen: false);

  if (attendanceProvider.currentPosition == null) {
    await _getCurrentLocation();
    if (attendanceProvider.currentPosition == null) {
      return;
    }
  }

  setState(() {
    _isSubmitting = true;
    _errorMessage = null;
  });

  try {
    // Kirim File langsung tanpa konversi manual
    final result = await attendanceProvider.checkIn(
        _capturedImage!, // Kirim File object
        attendanceProvider.currentPosition!);

    if (result['success']) {
      if (mounted) {
        final message = result['message'] ?? 'Absen masuk berhasil!';
        final isLate = message.contains('Perhatian: Gaji Anda akan dipotong');

        if (isLate) {
          _showLateWarning(message);
        } else {
          _showSuccessSnackbar(message);
        }

        setState(() {
          _capturedImage = null;
          _isSubmitting = false;
          _showRetakeButton = false;
        });

        attendanceProvider.fetchAttendanceData();
      }
    } else {
      setState(() {
        _errorMessage = result['message'] ?? 'Gagal melakukan absen masuk';
        _isSubmitting = false;
      });
    }
  } catch (e) {
    setState(() {
      _errorMessage = 'Error: ${e.toString()}';
      _isSubmitting = false;
    });
  }
}

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message.replaceAll('<br>', ''),
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF065F46),
        duration: const Duration(seconds: 5),
      ),
    );
  }

  void _showLateWarning(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFFFFF3CD),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFFFFEAA7), width: 2),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 50,
              color: Color(0xFF856404),
            ),
            const SizedBox(height: 16),
            const Text(
              'Perhatian!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF856404),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              message.replaceAll('<br>', ''),
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF856404),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEAA7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: Color(0xFF856404),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Gaji anda dipotong setiap kali terlambat absen masuk!',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF856404),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'MENGERTI',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF856404),
              ),
            ),
          ),
        ],
      ),
    );
  }

Future<void> _submitCheckOut() async {
  if (_capturedImage == null) {
    setState(() {
      _errorMessage = 'Silakan ambil foto terlebih dahulu';
    });
    return;
  }

  final attendanceProvider =
      Provider.of<AttendanceProvider>(context, listen: false);

  if (attendanceProvider.currentPosition == null) {
    await _getCurrentLocation();
    if (attendanceProvider.currentPosition == null) {
      return;
    }
  }

  setState(() {
    _isSubmitting = true;
    _errorMessage = null;
  });

  try {
    // Kirim File langsung tanpa konversi manual
    final result = await attendanceProvider.checkOut(
        _capturedImage!, // Kirim File object
        attendanceProvider.currentPosition!);

    if (result['success']) {
      if (mounted) {
        final message = result['message'] ?? 'Absen pulang berhasil!';
        final isEarlyCheckout = result['data']?['is_early_checkout'] == true;

        if (isEarlyCheckout) {
          _showEarlyCheckoutWarning(message);
        } else {
          _showSuccessSnackbar(message);
        }

        setState(() {
          _capturedImage = null;
          _isSubmitting = false;
          _showRetakeButton = false;
        });

        attendanceProvider.fetchAttendanceData();
      }
    } else {
      setState(() {
        _errorMessage = result['message'] ?? 'Gagal melakukan absen pulang';
        _isSubmitting = false;
      });
    }
  } catch (e) {
    setState(() {
      _errorMessage = 'Error: ${e.toString()}';
      _isSubmitting = false;
    });
  }
}

  void _showEarlyCheckoutWarning(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFFFFF3CD),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFFFFEAA7), width: 2),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 50,
              color: Color(0xFF856404),
            ),
            const SizedBox(height: 16),
            const Text(
              'Perhatian!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF856404),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              message.replaceAll('<br>', ''),
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF856404),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEAA7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: Color(0xFF856404),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Gaji anda akan dipotong karena pulang lebih cepat!',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF856404),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'MENGERTI',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF856404),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    return Container(
      width: double.infinity,
      height: 240,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFe9ecef),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(
                  Icons.camera_alt,
                  size: 60,
                  color: Color(0xFF6c757d),
                ),
                SizedBox(height: 12),
                Text(
                  'Kamera siap digunakan',
                  style: TextStyle(
                    color: Color(0xFF6c757d),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          // Dashed border overlay
          Positioned.fill(
            child: Container(
              margin: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.white.withOpacity(0.7),
                  width: 2,
                  style: BorderStyle.solid,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCapturedImage() {
    return Container(
      width: double.infinity,
      height: 240,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          _capturedImage!,
          width: double.infinity,
          height: 240,
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Widget _buildCheckInCard(AttendanceProvider attendanceProvider) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      margin: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF4361ee), Color(0xFF3f37c9)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: const Center(
              child: Text(
                'Absensi Pegawai',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Live clock - SAMA PERSIS DENGAN LARAVEL
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.access_time,
                        color: Color(0xFF6c757d),
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      StreamBuilder(
                        stream: Stream.periodic(const Duration(seconds: 1)),
                        builder: (context, snapshot) {
                          return Text(
                            DateFormat('d MMM yyyy HH:mm:ss')
                                .format(DateTime.now()),
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF6c757d),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                // Title - SAMA PERSIS DENGAN LARAVEL
                const Padding(
                  padding: EdgeInsets.only(bottom: 20),
                  child: Text(
                    'Absen Masuk',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF212529),
                    ),
                  ),
                ),

                // Camera label - SAMA PERSIS DENGAN LARAVEL
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Foto Selfie Absen Masuk',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF212529),
                    ),
                  ),
                ),

                // Camera preview/captured image
                _capturedImage == null
                    ? _buildCameraPreview()
                    : _buildCapturedImage(),

                // TOMBOL AMBIL FOTO - SAMA PERSIS DENGAN LARAVEL
                if (!_showRetakeButton)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ElevatedButton(
                      onPressed: _isTakingPhoto ? null : _takePhoto,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            const Color(0xFF4361ee), // Warna biru sama
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                      child: _isTakingPhoto
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.camera_alt, size: 18),
                                SizedBox(width: 8),
                                Text('Ambil Foto'),
                              ],
                            ),
                    ),
                  ),

                // TOMBOL ULANGI FOTO - SAMA PERSIS DENGAN LARAVEL
                if (_showRetakeButton)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ElevatedButton(
                      onPressed: _retakePhoto,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            const Color(0xFF6c757d), // Warna abu-abu sama
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.refresh, size: 18),
                          SizedBox(width: 8),
                          Text('Ulangi Foto'),
                        ],
                      ),
                    ),
                  ),

                // TOMBOL ABSEN MASUK - SAMA PERSIS DENGAN LARAVEL (DI BAWAH TOMBOL AMBIL FOTO)
                if (_showRetakeButton)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ElevatedButton(
                      onPressed: _isSubmitting || _isLoadingLocation
                          ? null
                          : _submitCheckIn,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            const Color(0xFF06d6a0), // Warna hijau sama
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                      child: _isSubmitting || _isLoadingLocation
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.login, size: 18),
                                SizedBox(width: 8),
                                Text('Absen Masuk'),
                              ],
                            ),
                    ),
                  ),

                // Loading text untuk lokasi - SAMA PERSIS DENGAN LARAVEL
                if (_isLoadingLocation)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF6c757d)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Mendapatkan lokasi...',
                          style: const TextStyle(
                            color: Color(0xFF6c757d),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Error message
                if (_errorMessage != null)
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFCA5A5)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error,
                            color: Color(0xFFDC2626), size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: Color(0xFFDC2626)),
                          ),
                        ),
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

  Widget _buildCheckOutCard(AttendanceProvider attendanceProvider) {
    final todayAttendance = attendanceProvider.todayAttendance;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      margin: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF4361ee), Color(0xFF3f37c9)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: const Center(
              child: Text(
                'Absensi Pegawai',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Live clock
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.access_time,
                        color: Color(0xFF6c757d),
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      StreamBuilder(
                        stream: Stream.periodic(const Duration(seconds: 1)),
                        builder: (context, snapshot) {
                          return Text(
                            DateFormat('d MMM yyyy HH:mm:ss')
                                .format(DateTime.now()),
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF6c757d),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                // Check-in success message - SAMA PERSIS DENGAN LARAVEL
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1FAE5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: Color(0xFF065F46), size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Anda sudah absen masuk hari ini:',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF065F46),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              attendanceProvider.formatTime(
                                  todayAttendance?['check_in_time']),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF065F46),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Title
                const Padding(
                  padding: EdgeInsets.only(bottom: 20),
                  child: Text(
                    'Absen Pulang',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF212529),
                    ),
                  ),
                ),

                // Camera label
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Foto Selfie Absen Pulang',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF212529),
                    ),
                  ),
                ),

                // Camera preview/captured image
                _capturedImage == null
                    ? _buildCameraPreview()
                    : _buildCapturedImage(),

                // TOMBOL AMBIL FOTO - SAMA PERSIS DENGAN LARAVEL
                if (!_showRetakeButton)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ElevatedButton(
                      onPressed: _isTakingPhoto ? null : _takePhoto,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4361ee),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                      child: _isTakingPhoto
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.camera_alt, size: 18),
                                SizedBox(width: 8),
                                Text('Ambil Foto'),
                              ],
                            ),
                    ),
                  ),

                // TOMBOL ULANGI FOTO - SAMA PERSIS DENGAN LARAVEL
                if (_showRetakeButton)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ElevatedButton(
                      onPressed: _retakePhoto,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6c757d),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.refresh, size: 18),
                          SizedBox(width: 8),
                          Text('Ulangi Foto'),
                        ],
                      ),
                    ),
                  ),

                // TOMBOL ABSEN PULANG - SAMA PERSIS DENGAN LARAVEL (DI BAWAH TOMBOL AMBIL FOTO)
                if (_showRetakeButton)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ElevatedButton(
                      onPressed: _isSubmitting || _isLoadingLocation
                          ? null
                          : _submitCheckOut,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            const Color(0xFFF72585), // Warna merah muda sama
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                      child: _isSubmitting || _isLoadingLocation
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.logout, size: 18),
                                SizedBox(width: 8),
                                Text('Absen Pulang'),
                              ],
                            ),
                    ),
                  ),

                // Loading text untuk lokasi
                if (_isLoadingLocation)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF6c757d)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Mendapatkan lokasi...',
                          style: const TextStyle(
                            color: Color(0xFF6c757d),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Error message
                if (_errorMessage != null)
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFCA5A5)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error,
                            color: Color(0xFFDC2626), size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: Color(0xFFDC2626)),
                          ),
                        ),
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

  Widget _buildCompletedCard(AttendanceProvider attendanceProvider) {
    final todayAttendance = attendanceProvider.todayAttendance;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      margin: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF4361ee), Color(0xFF3f37c9)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: const Center(
              child: Text(
                'Absensi Pegawai',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Live clock
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.access_time,
                        color: Color(0xFF6c757d),
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      StreamBuilder(
                        stream: Stream.periodic(const Duration(seconds: 1)),
                        builder: (context, snapshot) {
                          return Text(
                            DateFormat('d MMM yyyy HH:mm:ss')
                                .format(DateTime.now()),
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF6c757d),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                // Check-out success message - UBAH STATUS MENJADI LENGKAP
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1FAE5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: Color(0xFF065F46), size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Absensi hari ini selesai:',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF065F46),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Masuk: ${attendanceProvider.formatTime(todayAttendance?['check_in_time'])} - Pulang: ${attendanceProvider.formatTime(todayAttendance?['check_out_time'])}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF065F46),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Camera label
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Sesi Absensi Hari Ini Selesai',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF212529),
                    ),
                  ),
                ),

                // Camera preview
                _buildCameraPreview(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceHistory(AttendanceProvider attendanceProvider) {
    if (attendanceProvider.attendanceHistory.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              Icons.history,
              size: 60,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            const Text(
              'Belum ada riwayat absensi',
              style: TextStyle(
                color: Color(0xFF6c757d),
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Divider with text - SAMA PERSIS DENGAN LARAVEL
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 1,
                      color: Colors.grey.shade300,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: const Text(
                      'Riwayat Absensi',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF212529),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 1,
                      color: Colors.grey.shade300,
                    ),
                  ),
                ],
              ),
            ),

            ...attendanceProvider.attendanceHistory.map((attendance) {
              // Tentukan status berdasarkan data
              String status = 'Belum Pulang';
              if (attendance['check_out'] != null) {
                status =
                    'Lengkap'; // Ubah status menjadi "Lengkap" jika sudah check out
              } else if (attendance['is_late'] == true) {
                status = 'Terlambat';
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Date and Status Badge Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          attendance['date'] ?? '-',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFF4361ee),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: status == 'Terlambat'
                                ? const Color(0xFFFEF3C7)
                                : status == 'Belum Pulang'
                                    ? const Color(0xFFFEF3C7)
                                    : const Color(0xFFD1FAE5),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: status == 'Terlambat'
                                  ? const Color(0xFFFDE68A)
                                  : status == 'Belum Pulang'
                                      ? const Color(0xFFFDE68A)
                                      : const Color(0xFFA7F3D0),
                            ),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              color: status == 'Terlambat'
                                  ? const Color(0xFF92400E)
                                  : status == 'Belum Pulang'
                                      ? const Color(0xFF856404)
                                      : const Color(0xFF065F46),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Check-in time
                    Row(
                      children: [
                        const Expanded(
                          flex: 2,
                          child: Text(
                            'Masuk:',
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF6c757d),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            attendance['check_in'] ?? '-',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF212529),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // Check-in location
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Expanded(
                          flex: 2,
                          child: Text(
                            'Lokasi Masuk:',
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF6c757d),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.location_on,
                                size: 16,
                                color: Color(0xFF6c757d),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  attendance['check_in_location'] != null
                                      ? attendance['check_in_location']
                                      : (attendance['check_in_latitude'] !=
                                                  null &&
                                              attendance[
                                                      'check_in_longitude'] !=
                                                  null
                                          ? '${attendance['check_in_latitude']}, ${attendance['check_in_longitude']}'
                                          : 'N/A'),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF6c757d),
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    if (attendance['check_out'] != null) ...[
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: Color(0xFFdee2e6)),
                      const SizedBox(height: 12),

                      // Check-out time
                      Row(
                        children: [
                          const Expanded(
                            flex: 2,
                            child: Text(
                              'Pulang:',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF6c757d),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              attendance['check_out'] ?? '-',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF212529),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // Check-out location
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Expanded(
                            flex: 2,
                            child: Text(
                              'Lokasi Pulang:',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF6c757d),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.location_on,
                                  size: 16,
                                  color: Color(0xFF6c757d),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    attendance['check_out_location'] != null
                                        ? attendance['check_out_location']
                                        : (attendance['check_out_latitude'] !=
                                                    null &&
                                                attendance[
                                                        'check_out_longitude'] !=
                                                    null
                                            ? '${attendance['check_out_latitude']}, ${attendance['check_out_longitude']}'
                                            : 'N/A'),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF6c757d),
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFf5f7ff),
      appBar: AppBar(
        title: const Text('Absensi Pegawai'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<AttendanceProvider>(context, listen: false)
                  .fetchAttendanceData();
              setState(() {
                _capturedImage = null;
                _errorMessage = null;
                _showRetakeButton = false;
              });
            },
          ),
        ],
      ),
      body: Consumer<AttendanceProvider>(
        builder: (context, attendanceProvider, child) {
          if (attendanceProvider.isLoading &&
              attendanceProvider.todayAttendance == null) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (attendanceProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, color: Colors.red, size: 50),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Error: ${attendanceProvider.error}',
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      attendanceProvider.fetchAttendanceData();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4361ee),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            );
          }

          final todayAttendance = attendanceProvider.todayAttendance;
          final hasCheckedIn = todayAttendance?['has_checked_in'] == true;
          final hasCheckedOut = todayAttendance?['check_out_time'] != null;

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              children: [
                // Attendance card based on status
                if (hasCheckedOut)
                  _buildCompletedCard(attendanceProvider)
                else if (hasCheckedIn)
                  _buildCheckOutCard(attendanceProvider)
                else
                  _buildCheckInCard(attendanceProvider),

                // Attendance history
                _buildAttendanceHistory(attendanceProvider),

                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}
