import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:absensi_app/providers/auth_provider.dart';
import 'package:absensi_app/providers/dashboard_provider.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({Key? key}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (context, dashboardProvider, child) {
        if (dashboardProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (dashboardProvider.error != null) {
          return Center(
            child: Text('Error: ${dashboardProvider.error}'),
          );
        }
        
        final data = dashboardProvider.dashboardData;
        if (data == null) {
          return const Center(child: Text('No data available'));
        }
        
        final user = data['user'];
        final karyawan = data['karyawan'];
        final todayAttendance = data['today_attendance'];
        final calendarData = data['calendar_data'];
        final attendanceHistory = data['attendance_history'];
        final currentDate = data['current_date'];
        
        return Scaffold(
          backgroundColor: const Color(0xFFf8f9fa),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with profile and logout
                  _buildProfileHeader(context, karyawan, user),
                  
                  const SizedBox(height: 20),
                  
                  // Current date
                  _buildCurrentDate(currentDate),
                  
                  const SizedBox(height: 20),
                  
                  // Today's attendance card
                  _buildTodayAttendanceCard(todayAttendance, context),
                  
                  const SizedBox(height: 20),
                  
                  // Calendar card
                  _buildCalendarCard(calendarData),
                  
                  const SizedBox(height: 20),
                  
                  // Attendance history
                  _buildAttendanceHistoryCard(attendanceHistory),
                  
                  // Tambah padding di bawah untuk memberi ruang
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
  
  Widget _buildProfileHeader(BuildContext context, dynamic karyawan, dynamic user) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Profile info
        Row(
          children: [
            // Profile picture
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: const Color(0xFF4A89DC),
                borderRadius: BorderRadius.circular(25),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(25),
                child: karyawan?['profile_picture'] != null &&
                        karyawan['profile_picture'].toString().isNotEmpty
                    ? Image.network(
                        karyawan['profile_picture'],
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.person,
                            color: Colors.white,
                            size: 24,
                          );
                        },
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                  : null,
                              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          );
                        },
                      )
                    : const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 24,
                      ),
              ),
            ),
            const SizedBox(width: 15),
            // Name and position
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  karyawan?['nama'] ?? user['name'],
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user?['nip'] ?? user['nip'],
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6c757d),
                  ),
                ),
              ],
            ),
          ],
        ),
        
        // Logout dropdown - icon lebih kecil dengan container lebih kecil
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 2,
                spreadRadius: 1,
              ),
            ],
          ),
          child: PopupMenuButton(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: EdgeInsets.zero,
            icon: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person,
                color: Color(0xFF4e73df),
                size: 16,
              ),
            ),
            itemBuilder: (context) => [
              PopupMenuItem(
                height: 40,
                child: Row(
                  children: [
                    const Icon(
                      Icons.logout,
                      color: Color(0xFFdc3545),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Logout',
                      style: TextStyle(
                        color: Color(0xFFdc3545),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                onTap: () async {
                  await Future.delayed(Duration.zero);
                  _showLogoutConfirmation(context);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildCurrentDate(String currentDate) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.calendar_today,
            color: Color(0xFF6c757d),
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            currentDate,
            style: const TextStyle(
              color: Color(0xFF6c757d),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildTodayAttendanceCard(Map<String, dynamic> todayAttendance, BuildContext context) {
    final hasCheckedIn = todayAttendance['has_checked_in'] ?? false;
    final checkInTime = todayAttendance['check_in_time'];
    
    String formattedTime = '-';
    if (hasCheckedIn && checkInTime != null) {
      try {
        final dateTime = DateTime.parse(checkInTime);
        formattedTime = DateFormat('HH:mm').format(dateTime);
      } catch (e) {
        formattedTime = '-';
      }
    }
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A89DC), Color(0xFF6A8FD8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A89DC).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Status Hari Ini',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Status badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  hasCheckedIn ? 'Hadir' : 'Belum Absen',
                  style: const TextStyle(
                    color: Color(0xFF4A89DC),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              // Time
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formattedTime,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasCheckedIn ? 'Check-in' : 'Belum Absen',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Attend button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                // Navigasi ke MainScreen dengan tab index 2 (Absensi)
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/main',
                  (route) => false,
                  arguments: 2, // Tab index 2 untuk Absensi
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF4A89DC),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
                elevation: 0,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.camera_alt, size: 16),
                  SizedBox(width: 8),
                  Text(
                    'ABSEN SEKARANG',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildCalendarCard(List<dynamic> calendarData) {
    String monthYear = '';
    try {
      monthYear = DateFormat('MMMM yyyy', 'id_ID').format(DateTime.now());
    } catch (e) {
      // Fallback jika locale belum diinisialisasi
      monthYear = DateFormat('MMMM yyyy').format(DateTime.now());
    }
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kalender Absensi - $monthYear',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          
          // Day headers
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _CalendarHeader(text: 'Sen'),
              _CalendarHeader(text: 'Sel'),
              _CalendarHeader(text: 'Rab'),
              _CalendarHeader(text: 'Kam'),
              _CalendarHeader(text: 'Jum'),
              _CalendarHeader(text: 'Sab'),
              _CalendarHeader(text: 'Min'),
            ],
          ),
          
          const SizedBox(height: 12),
          
          // Calendar grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: calendarData.length,
            itemBuilder: (context, index) {
              final day = calendarData[index];
              return _CalendarDay(
                day: day['day'].toString(),
                status: day['status'],
              );
            },
          ),
          
          const SizedBox(height: 20),
          
          // Legend
          Wrap(
            spacing: 16,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _CalendarLegend(
                color: const Color(0xFF28a745),
                label: 'Sudah Absen (Masuk & Keluar)',
              ),
              _CalendarLegend(
                color: const Color(0xFFdc3545),
                label: 'Tidak Absen',
              ),
            ],
          ),
        ],
      ),
    );
  }
  
Widget _buildAttendanceHistoryCard(List<dynamic> attendanceHistory) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Riwayat Absensi',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (attendanceHistory.isEmpty)
            const Text(
              'Belum ada data absensi.',
              style: TextStyle(
                color: Color(0xFF6c757d),
              ),
            ),
          
          ...attendanceHistory.map<Widget>((item) {
            try {
              // Debug: Tampilkan struktur data
              print('Attendance item: $item');
              
              // Format data sesuai dengan API Laravel
              // Data dari API sudah dalam format:
              // {
              //   'date': 'd M Y',
              //   'check_in': 'H:i',
              //   'check_out': 'H:i' atau '-',
              //   'is_late': boolean,
              //   'duration': string
              // }
              
              // Ambil data langsung dari item
              final date = item['date'] ?? '';
              final checkIn = item['check_in'] ?? '-';
              final checkOut = item['check_out'] ?? '-';
              final isLate = item['is_late'] ?? false;
              final duration = item['duration'] ?? '-';
              
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.only(left: 15, bottom: 12),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: const Color(0xFF48CFAD),
                      width: 3,
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          date,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          isLate ? 'Terlambat' : 'Tepat waktu',
                          style: TextStyle(
                            color: isLate ? const Color(0xFFdc3545) : const Color(0xFF28a745),
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$checkIn - $checkOut',
                          style: const TextStyle(
                            color: Color(0xFF6c757d),
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          duration,
                          style: const TextStyle(
                            color: Color(0xFF6c757d),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            } catch (e) {
              print('Error parsing attendance history: $e');
              print('Item data: $item');
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                child: const Text(
                  'Data absensi tidak valid',
                  style: TextStyle(color: Colors.grey),
                ),
              );
            }
          }).toList(),
        ],
      ),
    );
  }
  
  Future<void> _showLogoutConfirmation(BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: const Text(
            'Konfirmasi Logout',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Apakah Anda yakin ingin logout?',
            style: TextStyle(
              fontSize: 14,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Batal',
                style: TextStyle(
                  color: Color(0xFF6c757d),
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Provider.of<AuthProvider>(context, listen: false).logout();
              },
              child: const Text(
                'Logout',
                style: TextStyle(
                  color: Color(0xFFdc3545),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CalendarHeader extends StatelessWidget {
  final String text;
  
  const _CalendarHeader({Key? key, required this.text}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        color: Color(0xFF6c757d),
      ),
    );
  }
}

class _CalendarDay extends StatelessWidget {
  final String day;
  final String status;
  
  const _CalendarDay({
    Key? key,
    required this.day,
    required this.status,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    if (status == 'empty' || day.isEmpty) {
      return Container();
    }
    
    Color backgroundColor = Colors.white;
    Color textColor = Colors.black;
    Border? border;
    
    if (status.contains('complete')) {
      backgroundColor = const Color(0xFF28a745);
      textColor = Colors.white;
    } else if (status.contains('absent')) {
      backgroundColor = const Color(0xFFdc3545);
      textColor = Colors.white;
    }
    
    if (status.contains('today')) {
      border = Border.all(color: const Color(0xFF4A89DC), width: 2);
    }
    
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: border ?? Border.all(color: const Color(0xFFe0e0e0)),
      ),
      child: Center(
        child: Text(
          day,
          style: TextStyle(
            color: textColor,
            fontSize: 12,
            fontWeight: FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _CalendarLegend extends StatelessWidget {
  final Color color;
  final String label;
  
  const _CalendarLegend({
    Key? key,
    required this.color,
    required this.label,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF6c757d),
          ),
        ),
      ],
    );
  }
}