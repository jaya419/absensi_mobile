import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:awesome_dialog/awesome_dialog.dart';
import '../providers/pengajuan_provider.dart';
import 'pengajuan_create_screen.dart';

class PengajuanListScreen extends StatefulWidget {
  const PengajuanListScreen({Key? key}) : super(key: key);
  
  @override
  _PengajuanListScreenState createState() => _PengajuanListScreenState();
}

class _PengajuanListScreenState extends State<PengajuanListScreen> {
  bool _initialLoadComplete = false;
  
  @override
  void initState() {
    super.initState();
    // Tunggu sampai widget selesai dibangun sebelum fetch data
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _fetchData();
      }
    });
  }
  
  Future<void> _fetchData() async {
    final provider = Provider.of<PengajuanProvider>(context, listen: false);
    
    // Hanya fetch jika belum pernah di-fetch
    if (!provider.hasFetched && !provider.isLoading) {
      await provider.fetchPengajuan();
    }
    
    if (mounted) {
      setState(() {
        _initialLoadComplete = true;
      });
    }
  }
  
  Future<void> _showDeleteConfirmation(BuildContext context, int id, String jenis) async {
    AwesomeDialog(
      context: context,
      dialogType: DialogType.warning,
      animType: AnimType.bottomSlide,
      title: 'Hapus Pengajuan?',
      desc: 'Apakah Anda yakin ingin menghapus pengajuan "$jenis"?\nTindakan ini tidak dapat dibatalkan.',
      btnCancelText: 'Batal',
      btnOkText: 'Hapus',
      btnCancelOnPress: () {},
      btnOkOnPress: () async {
        final pengajuanProvider = Provider.of<PengajuanProvider>(context, listen: false);
        final result = await pengajuanProvider.deletePengajuan(id);
        
        if (result['success'] == true) {
          // Refresh data langsung tanpa dialog konfirmasi
          await pengajuanProvider.fetchPengajuan(forceRefresh: true);
        } else {
          if (mounted) {
            _showErrorDialog(context, result['message'] ?? 'Gagal menghapus pengajuan');
          }
        }
      },
      btnOkColor: const Color(0xFFEF4444),
    ).show();
  }
  
  void _showErrorDialog(BuildContext context, String message) {
    AwesomeDialog(
      context: context,
      dialogType: DialogType.error,
      animType: AnimType.bottomSlide,
      title: 'Terjadi Kesalahan!',
      desc: message,
      btnOkText: 'OK',
      btnOkOnPress: () {},
      btnOkColor: const Color(0xFFEF4444),
    ).show();
  }
  
  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: const Color(0xFFe0f2fe),
                  borderRadius: BorderRadius.circular(60),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.shade100,
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.calendar_today,
                  size: 50,
                  color: Color(0xFF0ea5e9),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Tidak ada pengajuan cuti',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1e293b),
                ),
              ),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  'Anda belum mengajukan cuti apapun. Klik tombol di bawah ini untuk memulai pengajuan cuti baru.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF64748b),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const PengajuanCreateScreen(),
                    ),
                  );
                  
                  if (result == true && mounted) {
                    // Refresh dengan force refresh
                    final provider = Provider.of<PengajuanProvider>(context, listen: false);
                    await provider.fetchPengajuan(forceRefresh: true);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0ea5e9),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 3,
                  shadowColor: const Color(0xFF0ea5e9).withOpacity(0.3),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Ajukan Cuti Baru',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildPengajuanCard(Map<String, dynamic> pengajuan) {
    final jenis = pengajuan['jenis']?.toString() ?? '';
    final status = pengajuan['status']?.toString() ?? 'ditunda';
    final tanggalMulai = pengajuan['tanggal_mulai']?.toString() ?? '';
    final tanggalSelesai = pengajuan['tanggal_selesai']?.toString() ?? '';
    final alasan = pengajuan['alasan']?.toString() ?? '';    
    final createdAt = pengajuan['created_at']?.toString() ?? '';
    final id = pengajuan['id'] ?? 0;
    
    Color statusColor;
    String statusText;
    IconData statusIcon;
    
    switch (status) {
      case 'diterima':
        statusColor = const Color(0xFF10B981);
        statusText = 'Diterima';
        statusIcon = Icons.check_circle;
        break;
      case 'ditolak':
        statusColor = const Color(0xFFEF4444);
        statusText = 'Ditolak';
        statusIcon = Icons.cancel;
        break;
      default:
        statusColor = const Color(0xFFF59E0B);
        statusText = 'Ditunda';
        statusIcon = Icons.access_time;
    }
    
    Color statusBgColor = statusColor.withOpacity(0.1);
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        jenis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1e293b),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusBgColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: statusColor),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 14, color: statusColor),
                          const SizedBox(width: 4),
                          Text(
                            statusText,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Date row
                Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 16, color: Color(0xFF64748b)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_formatDate(tanggalMulai)} - ${_formatDate(tanggalSelesai)}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF64748b),
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Alasan
                const Text(
                  'Alasan:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1e293b),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  alasan,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF64748b),
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 12),
                
                // Created at
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 14, color: Color(0xFF64748b)),
                    const SizedBox(width: 6),
                    Text(
                      'Diajukan: ${_formatDate(createdAt)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748b),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Divider
          Divider(height: 1, color: Colors.grey.shade200),
          
          // Delete button
          Consumer<PengajuanProvider>(
            builder: (context, provider, child) {
              return InkWell(
                onTap: provider.isDeleting 
                    ? null 
                    : () => _showDeleteConfirmation(context, id, jenis),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: provider.isDeleting 
                        ? Colors.grey.shade200 
                        : const Color(0xFFFEF2F2),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(12),
                      bottomRight: Radius.circular(12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (provider.isDeleting)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFDC2626)),
                          ),
                        )
                      else
                        const Icon(Icons.delete, size: 16, color: Color(0xFFDC2626)),
                      const SizedBox(width: 8),
                      Text(
                        provider.isDeleting ? 'Menghapus...' : 'Hapus Pengajuan',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: provider.isDeleting 
                              ? Colors.grey.shade600 
                              : const Color(0xFFDC2626),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
  
  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd MMM yyyy', 'id_ID').format(date);
    } catch (e) {
      return dateString;
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFf8fafc),
      appBar: AppBar(
        title: const Text('Riwayat Pengajuan'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
        actions: [
          Consumer<PengajuanProvider>(
            builder: (context, provider, child) {
              return IconButton(
                icon: provider.isLoading 
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                onPressed: provider.isLoading 
                    ? null 
                    : () async {
                        // Refresh dengan force refresh
                        await provider.fetchPengajuan(forceRefresh: true);
                      },
              );
            },
          ),
        ],
      ),
      body: Consumer<PengajuanProvider>(
        builder: (context, pengajuanProvider, child) {
          // Tampilkan loading hanya saat initial load
          if (!_initialLoadComplete || (pengajuanProvider.isLoading && !pengajuanProvider.hasFetched)) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }
          
          // Tampilkan error jika ada
          if (pengajuanProvider.error != null && !pengajuanProvider.hasFetched) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, color: Colors.red, size: 50),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Error: ${pengajuanProvider.error}',
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      await pengajuanProvider.fetchPengajuan(forceRefresh: true);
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
          
          // Tampilkan empty state jika tidak ada data
          if (pengajuanProvider.pengajuanList.isEmpty) {
            return _buildEmptyState();
          }
          
          // Tampilkan list pengajuan
          return RefreshIndicator(
            onRefresh: () async {
              await pengajuanProvider.fetchPengajuan(forceRefresh: true);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Riwayat Pengajuan',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1e293b),
                        ),
                      ),
                      Text(
                        '${pengajuanProvider.pengajuanList.length} Pengajuan',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF64748b),
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Pengajuan list
                  ...pengajuanProvider.pengajuanList.map((pengajuan) {
                    return _buildPengajuanCard(pengajuan);
                  }).toList(),
                  
                  const SizedBox(height: 20),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: Consumer<PengajuanProvider>(
        builder: (context, provider, child) {
          return FloatingActionButton(
            onPressed: provider.isLoading || provider.isDeleting
                ? null
                : () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const PengajuanCreateScreen(),
                      ),
                    );
                    
                    if (result == true && mounted) {
                      // Refresh setelah membuat pengajuan baru
                      await provider.fetchPengajuan(forceRefresh: true);
                    }
                  },
            backgroundColor: provider.isLoading || provider.isDeleting
                ? Colors.grey
                : const Color(0xFF4361ee),
            child: const Icon(Icons.add, color: Colors.white),
          );
        },
      ),
    );
  }
}