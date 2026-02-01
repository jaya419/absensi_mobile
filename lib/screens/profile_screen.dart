import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/profile_provider.dart';
import '../models/profile_model.dart';
import 'profile_edit_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);
  
  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProfileProvider>(context, listen: false).fetchProfile();
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFf8fafc),
      appBar: AppBar(
        title: const Text('Profil Saya'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
      ),
      body: Consumer<ProfileProvider>(
        builder: (context, profileProvider, child) {
          if (profileProvider.isLoading && profileProvider.profileData == null) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }
          
          if (profileProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, color: Colors.red, size: 50),
                  const SizedBox(height: 16),
                  Text(
                    'Error: ${profileProvider.error}',
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      profileProvider.fetchProfile();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }
          
          final profileData = profileProvider.profileData;
          
          if (profileData == null || !profileData.hasProfile || profileData.karyawan == null) {
            return const Center(
              child: Text(
                'Profil tidak ditemukan',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }
          
          return _buildProfileContent(profileData);
        },
      ),
      floatingActionButton: Consumer<ProfileProvider>(
        builder: (context, profileProvider, child) {
          if (profileProvider.profileData?.karyawan == null) return const SizedBox();
          
          return FloatingActionButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProfileEditScreen(
                    karyawan: profileProvider.profileData!.karyawan!,
                  ),
                ),
              ).then((_) {
                // Refresh after edit
                profileProvider.fetchProfile();
              });
            },
            backgroundColor: const Color(0xFF4f46e5),
            child: const Icon(Icons.edit, color: Colors.white),
          );
        },
      ),
    );
  }
  
  Widget _buildProfileContent(ProfileData profileData) {
    final user = profileData.user;
    final karyawan = profileData.karyawan!;
    
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const SizedBox(height: 20),
                // Profile Picture - CENTERED
                Center(
                  child: Stack(
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.white,
                            width: 4,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                            ),
                          ],
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: karyawan.profilePicture != null && karyawan.profilePicture!.isNotEmpty
                              ? Image.network(
                                  karyawan.profilePicture!,
                                  fit: BoxFit.cover,
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return Container(
                                      color: const Color(0xFFeef2ff),
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          value: loadingProgress.expectedTotalBytes != null
                                              ? loadingProgress.cumulativeBytesLoaded /
                                                  loadingProgress.expectedTotalBytes!
                                              : null,
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    );
                                  },
                                  errorBuilder: (context, error, stackTrace) {
                                    print('Error loading image: $error');
                                    print('Image URL: ${karyawan.profilePicture}');
                                    return Container(
                                      color: const Color(0xFFeef2ff),
                                      child: const Icon(
                                        Icons.person,
                                        size: 50,
                                        color: Color(0xFF4f46e5),
                                      ),
                                    );
                                  },
                                )
                              : Container(
                                  color: const Color(0xFFeef2ff),
                                  child: const Icon(
                                    Icons.person,
                                    size: 50,
                                    color: Color(0xFF4f46e5),
                                  ),
                                ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: const Color(0xFF4f46e5),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  karyawan.nama,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1e293b),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  '${user.position} • ${user.department}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF64748b),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Personal Information Card
                _buildSectionCard(
                  icon: Icons.person,
                  title: 'Informasi Pribadi',
                  children: [
                    _buildInfoRow('NIP', user.nip, Icons.fingerprint),
                    _buildInfoRow('Jenis Kelamin', karyawan.jenisKelamin, Icons.transgender),
                    _buildInfoRow('Email', karyawan.email, Icons.email),
                    _buildInfoRow('Telepon', karyawan.noHp, Icons.phone),
                    _buildInfoRow('Alamat', karyawan.alamat, Icons.location_on),
                    _buildInfoRow('Bergabung', 
                      DateFormat('dd MMMM yyyy').format(DateTime.parse(user.joinDate)),
                      Icons.calendar_today,
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Employment Details Card
                _buildSectionCard(
                  icon: Icons.business_center,
                  title: 'Detail Kepegawaian',
                  children: [
                    // Salary Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFf0f9ff), Color(0xFFf5f3ff)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFe2e8f0)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF4f46e5), Color(0xFF8b5cf6)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.attach_money,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Gaji Pokok',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748b),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  'Rp ${NumberFormat('#,###').format(user.salary)}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1e293b),
                                  ),
                                ),
                                if (profileData.totalDeductions > 0)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      'Potongan: Rp ${NumberFormat('#,###').format(profileData.totalDeductions)}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFFef4444),
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 2),
                                Text(
                                  'Gaji Bersih: Rp ${NumberFormat('#,###').format(profileData.netSalary)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF10b981),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    _buildDetailRow(Icons.work, 'Posisi', user.position),
                    const SizedBox(height: 12),
                    _buildDetailRow(Icons.military_tech, 'Pangkat', user.pangkat),
                    const SizedBox(height: 12),
                    _buildDetailRow(Icons.apartment, 'Departemen', user.department),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(color: const Color(0xFFe2e8f0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFFeef2ff),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        icon,
                        size: 18,
                        color: const Color(0xFF4f46e5),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1e293b),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
  
  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: const Color(0xFF4f46e5),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748b),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF1e293b),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFeef2ff),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 18,
            color: const Color(0xFF4f46e5),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748b),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF1e293b),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}