import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/profile_model.dart';

class ProfileProvider with ChangeNotifier {
  ProfileData? _profileData;
  bool _isLoading = false;
  String? _error;

  ProfileData? get profileData => _profileData;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchProfile() async {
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
        Uri.parse('http://10.148.154.186:8000/api/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (kDebugMode) {
        print('Profile response status: ${response.statusCode}');
        print('Profile response body: ${response.body}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          try {
            if (kDebugMode) {
              print('=== DEBUG: Profile Data ===');
              print('User ID type: ${data['data']['user']['id'].runtimeType}');
              print(
                  'Salary type: ${data['data']['user']['salary'].runtimeType}');
              print('Salary value: ${data['data']['user']['salary']}');
              print(
                  'Total deductions type: ${data['data']['total_deductions'].runtimeType}');
              print(
                  'Total deductions value: ${data['data']['total_deductions']}');
              print(
                  'Net salary type: ${data['data']['net_salary'].runtimeType}');
              print('Net salary value: ${data['data']['net_salary']}');
              if (data['data']['karyawan'] != null) {
                print(
                    'Karyawan ID type: ${data['data']['karyawan']['id'].runtimeType}');
              }
              print('=========================');
            }
            _profileData = ProfileData.fromJson(data['data']);
            _error = null;
          } catch (e) {
            if (kDebugMode) {
              print('Error parsing profile data: $e');
              print('Data received: ${data['data']}');
            }
            throw Exception('Error parsing profile data: $e');
          }
        } else {
          throw Exception(data['message'] ?? 'Failed to load profile');
        }
      } else if (response.statusCode == 401) {
        throw Exception('Sesi berakhir, silakan login kembali');
      } else {
        throw Exception('Failed to load profile data (${response.statusCode})');
      }
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) {
        print('Profile error: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> checkProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        return {'success': false, 'message': 'Token not found'};
      }

      final response = await http.get(
        Uri.parse('http://10.148.154.186:8000/api/profile/check'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (kDebugMode) {
        print('Check profile response: ${response.body}');
      }

      final data = json.decode(response.body);
      return data;
    } catch (e) {
      if (kDebugMode) {
        print('Check profile error: $e');
      }
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> createProfile(Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        return {'success': false, 'message': 'Token not found'};
      }

      final response = await http.post(
        Uri.parse('http://10.148.154.186:8000/api/profile/store'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(data),
      );

      if (kDebugMode) {
        print('Create profile response: ${response.body}');
      }

      final result = json.decode(response.body);
      if (result['success']) {
        await fetchProfile(); // Refresh profile data
      }
      return result;
    } catch (e) {
      if (kDebugMode) {
        print('Create profile error: $e');
      }
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateProfile(
      int id, Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        return {'success': false, 'message': 'Token not found'};
      }

      final response = await http.put(
        Uri.parse('http://10.148.154.186:8000/api/profile/update/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(data),
      );

      if (kDebugMode) {
        print('Update profile response: ${response.body}');
      }

      final result = json.decode(response.body);
      if (result['success']) {
        await fetchProfile(); // Refresh profile data
      }
      return result;
    } catch (e) {
      if (kDebugMode) {
        print('Update profile error: $e');
      }
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> uploadImage(String base64Image) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        return {'success': false, 'message': 'Token not found'};
      }

      final response = await http.post(
        Uri.parse('http://10.148.154.186:8000/api/profile/upload-image'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({'image': base64Image}),
      );

      return json.decode(response.body);
    } catch (e) {
      if (kDebugMode) {
        print('Upload image error: $e');
      }
      return {'success': false, 'message': e.toString()};
    }
  }

  void clearProfile() {
    _profileData = null;
    _error = null;
    notifyListeners();
  }
}
