class ProfileData {
  final UserData user;
  final EmployeeData? karyawan;
  final double totalDeductions;
  final double netSalary;
  final List<AttendanceData> recentAttendances;
  final bool hasProfile;

  ProfileData({
    required this.user,
    this.karyawan,
    required this.totalDeductions,
    required this.netSalary,
    required this.recentAttendances,
    required this.hasProfile,
  });

  factory ProfileData.fromJson(Map<String, dynamic> json) {
    return ProfileData(
      user: UserData.fromJson(json['user']),
      karyawan: json['karyawan'] != null 
          ? EmployeeData.fromJson(json['karyawan']) 
          : null,
      totalDeductions: _parseDouble(json['total_deductions']),
      netSalary: _parseDouble(json['net_salary']),
      recentAttendances: json['recent_attendances'] != null 
          ? List<AttendanceData>.from(
              json['recent_attendances'].map((x) => AttendanceData.fromJson(x))
            )
          : [],
      hasProfile: json['has_profile'] ?? false,
    );
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}

class UserData {
  final int id;
  final String name;
  final String nip;
  final String email;
  final String position;
  final String department;
  final String pangkat;
  final double salary;
  final String joinDate;

  UserData({
    required this.id,
    required this.name,
    required this.nip,
    required this.email,
    required this.position,
    required this.department,
    required this.pangkat,
    required this.salary,
    required this.joinDate,
  });

  factory UserData.fromJson(Map<String, dynamic> json) {
    return UserData(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      nip: json['nip'] ?? '',
      email: json['email'] ?? '',
      position: json['position'] ?? '',
      department: json['department'] ?? '',
      pangkat: json['pangkat'] ?? '',
      salary: (json['salary'] as num?)?.toDouble() ?? 0.0,
      joinDate: json['join_date'] ?? '',
    );
  }
}

class EmployeeData {
  final int id;
  final String nama;
  final String alamat;
  final String jenisKelamin;
  final String noHp;
  final String email;
  final String? profilePicture;

  EmployeeData({
    required this.id,
    required this.nama,
    required this.alamat,
    required this.jenisKelamin,
    required this.noHp,
    required this.email,
    this.profilePicture,
  });

  factory EmployeeData.fromJson(Map<String, dynamic> json) {
    return EmployeeData(
      id: json['id'] ?? 0,
      nama: json['nama'] ?? '',
      alamat: json['alamat'] ?? '',
      jenisKelamin: json['jenis_kelamin'] ?? '',
      noHp: json['no_hp'] ?? '',
      email: json['email'] ?? '',
      profilePicture: json['profile_picture'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nama': nama,
      'alamat': alamat,
      'jenis_kelamin': jenisKelamin,
      'no_hp': noHp,
      'email': email,
    };
  }
}

class AttendanceData {
  final int id;
  final String date;
  final String day;
  final String? checkIn;
  final String? checkOut;
  final String status;

  AttendanceData({
    required this.id,
    required this.date,
    required this.day,
    this.checkIn,
    this.checkOut,
    required this.status,
  });

  factory AttendanceData.fromJson(Map<String, dynamic> json) {
    return AttendanceData(
      id: json['id'] ?? 0,
      date: json['date'] ?? '',
      day: json['day'] ?? '',
      checkIn: json['check_in'],
      checkOut: json['check_out'],
      status: json['status'] ?? '',
    );
  }
}