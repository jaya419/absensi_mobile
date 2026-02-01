import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthProvider with ChangeNotifier {
  final SharedPreferences prefs;
  String? _token;
  Map<String, dynamic>? _user;
  bool _isLoading = true;
  bool _isAuthenticated = false;

  AuthProvider({required this.prefs}) {
    _loadToken();
  }

  String? get token => _token;
  Map<String, dynamic>? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;

  Future<void> _loadToken() async {
    _token = prefs.getString('token');
    final userString = prefs.getString('user');
    if (userString != null) {
      _user = json.decode(userString);
    }
    _isAuthenticated = _token != null;
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> login(String nip, String password) async {
    try {
      final response = await http.post(
        Uri.parse('http://10.148.154.186:8000/api/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'nip': nip,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _token = data['token'];
        _user = data['user'];

        // Simpan token secara permanen
        await prefs.setString('token', _token!);
        await prefs.setString('user', json.encode(_user));

        _isAuthenticated = true;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Login error: $e');
      }
      return false;
    }
  }

  Future<void> logout() async {
    if (_token != null) {
      try {
        await http.post(
          Uri.parse('http://10.148.154.186:8000/api/logout'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $_token',
          },
        );
      } catch (e) {
        if (kDebugMode) {
          print('Logout error: $e');
        }
      }
    }

    // Hapus token dari penyimpanan
    await prefs.remove('token');
    await prefs.remove('user');

    _token = null;
    _user = null;
    _isAuthenticated = false;
    notifyListeners();
  }
}
