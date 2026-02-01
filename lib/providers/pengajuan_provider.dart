import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class PengajuanProvider with ChangeNotifier {
  List<dynamic> _pengajuanList = [];
  bool _isLoading = false;
  String? _error;
  bool _hasFetched = false;
  bool _isFetching = false;
  bool _isDeleting = false;

  List<dynamic> get pengajuanList => _pengajuanList;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasFetched => _hasFetched;
  bool get isDeleting => _isDeleting;

  Future<void> fetchPengajuan({bool forceRefresh = false}) async {
    // JANGAN fetch jika sudah fetching
    if (_isFetching) return;

    // JANGAN fetch jika sudah fetched dan bukan force refresh
    if (_hasFetched && !forceRefresh) return;

    _isFetching = true;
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
        Uri.parse('http://10.148.154.186:8000/api/pengajuan'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          _pengajuanList = data['data'] ?? [];
          _hasFetched = true;
        } else {
          throw Exception(data['message'] ?? 'Failed to load pengajuan data');
        }
      } else {
        throw Exception(
            'Failed to load pengajuan data (${response.statusCode})');
      }
    } catch (e) {
      _error = e.toString();
      _hasFetched = false;
      if (kDebugMode) {
        print('Pengajuan error: $e');
      }
    } finally {
      _isLoading = false;
      _isFetching = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> createPengajuan(Map<String, dynamic> data,
      {String? filePath}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        return {'success': false, 'message': 'Token not found'};
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('http://10.148.154.186:8000/api/pengajuan/store'),
      );

      request.headers['Authorization'] = 'Bearer $token';

      // Add form fields
      request.fields['jenis'] = data['jenis'] ?? '';
      request.fields['tanggal_mulai'] = data['tanggal_mulai'] ?? '';
      request.fields['tanggal_selesai'] = data['tanggal_selesai'] ?? '';
      request.fields['alasan'] = data['alasan'] ?? '';

      // Add file if exists
      if (filePath != null) {
        request.files.add(await http.MultipartFile.fromPath(
          'lampiran',
          filePath,
        ));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      final result = json.decode(response.body);

      if (result['success']) {
        // Reset flag untuk fetch ulang
        _hasFetched = false;
      }

      return result;
    } catch (e) {
      if (kDebugMode) {
        print('Create pengajuan error: $e');
      }
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deletePengajuan(int id) async {
    _isDeleting = true;
    _error = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        _isDeleting = false;
        notifyListeners();
        return {'success': false, 'message': 'Token tidak ditemukan'};
      }

      final response = await http.delete(
        Uri.parse('http://10.148.154.186:8000/api/pengajuan/destroy/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final result = json.decode(response.body);

      if (result['success']) {
        // Hapus item dari list lokal
        _pengajuanList.removeWhere((item) => (item['id'] ?? 0) == id);
        notifyListeners();
      }

      _isDeleting = false;
      notifyListeners();
      return result;
    } catch (e) {
      _isDeleting = false;
      _error = e.toString();
      notifyListeners();

      if (kDebugMode) {
        print('Delete pengajuan error: $e');
      }
      return {
        'success': false,
        'message': 'Terjadi kesalahan: ${e.toString()}'
      };
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void reset() {
    _hasFetched = false;
    _pengajuanList = [];
    notifyListeners();
  }
}
