import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';

class AttendanceProvider with ChangeNotifier {
  Map<String, dynamic>? _todayAttendance;
  Map<String, dynamic>? _attendanceConfig;
  List<dynamic> _attendanceHistory = [];
  bool _isLoading = false;
  String? _error;
  Position? _currentPosition;
  List<Map<String, dynamic>> _deductionDetails = [];

  Map<String, dynamic>? get todayAttendance => _todayAttendance;
  Map<String, dynamic>? get attendanceConfig => _attendanceConfig;
  List<dynamic> get attendanceHistory => _attendanceHistory;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Position? get currentPosition => _currentPosition;
  List<Map<String, dynamic>> get deductionDetails => _deductionDetails;

  Future<void> fetchAttendanceData() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        throw Exception('Token not found');
      }

      final response = await http.get(
        Uri.parse('http://10.148.154.186:8000/api/attendance'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          _todayAttendance = data['data']['today_attendance'];
          _attendanceConfig = data['data']['config'];
          _attendanceHistory = data['data']['attendance_history'] ?? [];

          if (data['data']['deduction_details'] != null) {
            _deductionDetails = List<Map<String, dynamic>>.from(
                data['data']['deduction_details']);
          } else {
            _deductionDetails = [];
          }

          if (kDebugMode) {
            print('Attendance data loaded successfully');
            print('Today attendance: $_todayAttendance');
            print('Has checked in: ${_todayAttendance?['has_checked_in']}');
            print('Deduction details: $_deductionDetails');
          }
        } else {
          throw Exception(data['message'] ?? 'Failed to load attendance data');
        }
      } else {
        throw Exception(
            'Failed to load attendance data (${response.statusCode})');
      }
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) {
        print('Attendance error: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Position> getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied');
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 30),
      );

      _currentPosition = position;
      notifyListeners();

      return position;
    } catch (e) {
      if (kDebugMode) {
        print('Location error: $e');
      }
      rethrow;
    }
  }

  // Method baru untuk compress dan encode image
  Future<String?> _processImage(File imageFile) async {
    try {
      // Compress image terlebih dahulu
      final compressedBytes = await FlutterImageCompress.compressWithFile(
        imageFile.absolute.path,
        quality: 85,
        minWidth: 1280,
        minHeight: 720,
        format: CompressFormat.jpeg,
      );

      if (compressedBytes == null) {
        throw Exception('Failed to compress image');
      }

      // Validate ukuran (max 5MB)
      if (compressedBytes.length > 5 * 1024 * 1024) {
        throw Exception('Image too large (max 5MB)');
      }

      // Convert to base64
      String base64Image = base64Encode(compressedBytes);

      // Add data URL prefix
      return 'data:image/jpeg;base64,$base64Image';
    } catch (e) {
      if (kDebugMode) {
        print('Image processing error: $e');
      }
      return null;
    }
  }

  Future<Map<String, dynamic>> checkIn(
      File imageFile, Position position) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        return {'success': false, 'message': 'Token not found'};
      }

      // Process image dengan compression
      final base64Image = await _processImage(imageFile);

      if (base64Image == null) {
        return {
          'success': false,
          'message': 'Gagal memproses foto. Silakan coba lagi.'
        };
      }

      final data = {
        'photo': base64Image,
        'latitude': position.latitude,
        'longitude': position.longitude,
      };

      if (kDebugMode) {
        print('Sending check-in request...');
        print('Image size: ${base64Image.length} bytes');
        print('Latitude: ${position.latitude}');
        print('Longitude: ${position.longitude}');
      }

      final response = await http
          .post(
        Uri.parse('http://10.148.154.186:8000/api/attendance/check-in'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(data),
      )
          .timeout(
        Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Request timeout. Silakan coba lagi.');
        },
      );

      if (kDebugMode) {
        print('Response status: ${response.statusCode}');
        print('Response body: ${response.body}');
      }

      // Validasi response body tidak kosong
      if (response.body.isEmpty) {
        return {
          'success': false,
          'message':
              'Server tidak memberikan response. Status: ${response.statusCode}'
        };
      }

      // Coba decode JSON
      Map<String, dynamic> result;
      try {
        result = json.decode(response.body);
      } catch (e) {
        return {
          'success': false,
          'message':
              'Invalid response from server: ${response.body.substring(0, response.body.length > 100 ? 100 : response.body.length)}'
        };
      }

      if (result['success']) {
        await fetchAttendanceData();
      }

      return result;
    } on http.ClientException catch (e) {
      if (kDebugMode) {
        print('Client error: $e');
      }
      return {
        'success': false,
        'message':
            'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.'
      };
    } on FormatException catch (e) {
      if (kDebugMode) {
        print('Format error: $e');
      }
      return {
        'success': false,
        'message':
            'Response dari server tidak valid. Silakan hubungi administrator.'
      };
    } catch (e) {
      if (kDebugMode) {
        print('Check-in error: $e');
      }
      return {'success': false, 'message': 'Error: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> checkOut(
      File imageFile, Position position) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        return {'success': false, 'message': 'Token not found'};
      }

      // Process image dengan compression
      final base64Image = await _processImage(imageFile);

      if (base64Image == null) {
        return {
          'success': false,
          'message': 'Gagal memproses foto. Silakan coba lagi.'
        };
      }

      final data = {
        'photo': base64Image,
        'latitude': position.latitude,
        'longitude': position.longitude,
      };

      if (kDebugMode) {
        print('Sending check-out request...');
        print('Image size: ${base64Image.length} bytes');
      }

      final response = await http
          .post(
        Uri.parse('http://10.148.154.186:8000/api/attendance/check-out'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(data),
      )
          .timeout(
        Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Request timeout. Silakan coba lagi.');
        },
      );

      if (kDebugMode) {
        print('Response status: ${response.statusCode}');
        print('Response body: ${response.body}');
      }

      final result = json.decode(response.body);

      if (result['success']) {
        await fetchAttendanceData();
      }

      return result;
    } catch (e) {
      if (kDebugMode) {
        print('Check-out error: $e');
      }
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<XFile?> takePhoto() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 85,
        maxWidth: 1280,
        maxHeight: 720,
      );

      return photo;
    } catch (e) {
      if (kDebugMode) {
        print('Camera error: $e');
      }
      return null;
    }
  }

  String formatTime(String? timeString) {
    if (timeString == null) return '-';
    try {
      final dateTime = DateTime.parse(timeString);
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return timeString;
    }
  }

  String formatDate(String? dateString) {
    if (dateString == null) return '-';
    try {
      final dateTime = DateTime.parse(dateString);
      return '${dateTime.day.toString().padLeft(2, '0')} ${_getMonthName(dateTime.month)} ${dateTime.year}';
    } catch (e) {
      return dateString;
    }
  }

  String _getMonthName(int month) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des'
    ];
    return months[month - 1];
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
