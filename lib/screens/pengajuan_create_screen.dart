import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/pengajuan_provider.dart';
import '../providers/profile_provider.dart';

class PengajuanCreateScreen extends StatefulWidget {
  const PengajuanCreateScreen({Key? key}) : super(key: key);
  
  @override
  _PengajuanCreateScreenState createState() => _PengajuanCreateScreenState();
}

class _PengajuanCreateScreenState extends State<PengajuanCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _alasanController = TextEditingController();
  
  String? _jenis = 'Izin';
  DateTime? _tanggalMulai;
  DateTime? _tanggalSelesai;
  File? _lampiranFile;
  String? _fileName;
  
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;
  
  final ImagePicker _picker = ImagePicker();
  final List<String> _jenisList = ['Izin', 'Cuti', 'Sakit'];
  
  @override
  void initState() {
    super.initState();
    _tanggalMulai = DateTime.now();
    _tanggalSelesai = DateTime.now().add(const Duration(days: 1));
    
    // Check if profile is complete
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkProfileComplete();
    });
  }
  
  Future<void> _checkProfileComplete() async {
    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    await profileProvider.fetchProfile();
    
    final profileData = profileProvider.profileData;
    if (profileData == null || !profileData.hasProfile || profileData.karyawan == null) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Profil Tidak Lengkap'),
            content: const Text('Silakan lengkapi profil terlebih dahulu sebelum mengajukan cuti.'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context); // Go back
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }
  
  Future<void> _pickFile() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      
      if (file != null && mounted) {
        // Check file size (max 5MB)
        final fileSize = await File(file.path).length();
        if (fileSize > 5 * 1024 * 1024) {
          if (mounted) {
            _showSnackBar('Ukuran file terlalu besar (maksimal 5MB)', Colors.red);
          }
          return;
        }
        
        setState(() {
          _lampiranFile = File(file.path);
          _fileName = file.name;
        });
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Gagal memilih file', Colors.red);
      }
    }
  }
  
  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
      ),
    );
  }
  
  int _calculateDuration() {
    if (_tanggalMulai != null && _tanggalSelesai != null) {
      return _tanggalSelesai!.difference(_tanggalMulai!).inDays + 1;
    }
    return 0;
  }
  
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    if (_tanggalMulai == null || _tanggalSelesai == null) {
      _showSnackBar('Silakan pilih tanggal', Colors.red);
      return;
    }
    
    if (_tanggalSelesai!.isBefore(_tanggalMulai!)) {
      _showSnackBar('Tanggal selesai harus setelah tanggal mulai', Colors.red);
      return;
    }
    
    FocusScope.of(context).unfocus();
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });
    
    try {
      final pengajuanProvider = Provider.of<PengajuanProvider>(context, listen: false);
      
      final data = {
        'jenis': _jenis,
        'tanggal_mulai': DateFormat('yyyy-MM-dd').format(_tanggalMulai!),
        'tanggal_selesai': DateFormat('yyyy-MM-dd').format(_tanggalSelesai!),
        'alasan': _alasanController.text.trim(),
      };
      
      final result = await pengajuanProvider.createPengajuan(
        data,
        filePath: _lampiranFile?.path,
      );
      
      if (result['success']) {
        if (mounted) {
          setState(() {
            _successMessage = result['message'] ?? 'Pengajuan berhasil dikirim!';
          });
          
          _showSnackBar(_successMessage!, Colors.green);
          
          await Future.delayed(const Duration(milliseconds: 500));
          
          // Clear form
          _formKey.currentState?.reset();
          setState(() {
            _lampiranFile = null;
            _fileName = null;
            _tanggalMulai = DateTime.now();
            _tanggalSelesai = DateTime.now().add(const Duration(days: 1));
            _jenis = 'Izin';
            _alasanController.clear();
          });
          
          // Navigate back after successful submission
          await Future.delayed(const Duration(milliseconds: 300));
          Navigator.pop(context);
        }
      } else {
        if (mounted) {
          setState(() {
            _errorMessage = result['message'] ?? 'Terjadi kesalahan';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error: ${e.toString()}';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
  
  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate ? _tanggalMulai! : _tanggalSelesai!,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF4361ee),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF4361ee),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _tanggalMulai = picked;
          if (_tanggalSelesai != null && _tanggalSelesai!.isBefore(picked)) {
            _tanggalSelesai = picked.add(const Duration(days: 1));
          }
        } else {
          _tanggalSelesai = picked;
        }
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final duration = _calculateDuration();
    
    return Scaffold(
      backgroundColor: const Color(0xFFf0f9ff),
      appBar: AppBar(
        title: const Text(
          'Buat Pengajuan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Error message
                if (_errorMessage != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFdc3545).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFdc3545)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error, color: Color(0xFFdc3545), size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFFdc3545),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                
                // Success message
                if (_successMessage != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10b981).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF10b981)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Color(0xFF10b981), size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _successMessage!,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF10b981),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                
                // Jenis Pengajuan Card - DIUBAH MENJADI DROPDOWN
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Jenis Pengajuan',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1e293b),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: DropdownButton<String>(
                            value: _jenis,
                            isExpanded: true,
                            underline: const SizedBox(),
                            icon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black,
                            ),
                            onChanged: (String? newValue) {
                              setState(() {
                                _jenis = newValue!;
                              });
                            },
                            items: _jenisList
                                .map<DropdownMenuItem<String>>((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(value),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Tanggal Card
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Periode Pengajuan',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1e293b),
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Tanggal Mulai
                        GestureDetector(
                          onTap: () => _selectDate(context, true),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today, size: 20, color: Color(0xFF4361ee)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Tanggal Mulai',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      Text(
                                        _tanggalMulai != null
                                            ? DateFormat('dd MMMM yyyy', 'id_ID').format(_tanggalMulai!)
                                            : 'Pilih tanggal',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.arrow_drop_down, color: Colors.grey),
                              ],
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 12),
                        
                        // Tanggal Selesai
                        GestureDetector(
                          onTap: () => _selectDate(context, false),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today, size: 20, color: Color(0xFF4361ee)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Tanggal Selesai',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      Text(
                                        _tanggalSelesai != null
                                            ? DateFormat('dd MMMM yyyy', 'id_ID').format(_tanggalSelesai!)
                                            : 'Pilih tanggal',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.arrow_drop_down, color: Colors.grey),
                              ],
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Durasi Card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFe0f2fe),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFbae6fd)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0ea5e9),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.calendar_month, color: Colors.white, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Durasi Cuti',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF64748b),
                                      ),
                                    ),
                                    Text(
                                      '$duration Hari',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1e293b),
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
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Alasan Card - DIUBAH MENJADI KOLOM PENUH
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Alasan Pengajuan',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1e293b),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _alasanController,
                          maxLines: 4,
                          decoration: InputDecoration(
                            hintText: 'Tuliskan alasan pengajuan cuti Anda...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: Colors.grey),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: Color(0xFF4361ee)),
                            ),
                            contentPadding: const EdgeInsets.all(12),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Alasan harus diisi';
                            }
                            if (value.length < 10) {
                              return 'Alasan minimal 10 karakter';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Lampiran Card - DIUBAH MENJADI SEPERTI ALASAN PENGJUAN
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Lampiran (Opsional)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1e293b),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Surat keterangan dokter/surat izin',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748b),
                          ),
                        ),
                        const SizedBox(height: 12),
                        
                        // Container untuk area upload
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: Colors.grey.shade50,
                            border: Border.all(
                              color: Colors.grey.shade300,
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.cloud_upload_outlined,
                                size: 48,
                                color: Colors.blue.shade400,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Upload Surat Keterangan',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF1e293b),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Format: PDF, JPG, PNG (maks. 5MB)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: _pickFile,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF4361ee),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                      horizontal: 20,
                                    ),
                                  ),
                                  icon: const Icon(Icons.upload_file, size: 20),
                                  label: const Text(
                                    'Pilih File',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        // Tampilkan file yang sudah dipilih
                        if (_fileName != null)
                          Container(
                            margin: const EdgeInsets.only(top: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.blue.shade100),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF4361ee),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(
                                    Icons.insert_drive_file,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _fileName!,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF1e293b),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'File terlampir',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, size: 20),
                                  color: Colors.red,
                                  onPressed: () {
                                    setState(() {
                                      _lampiranFile = null;
                                      _fileName = null;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Submit Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submitForm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4361ee),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 3,
                      shadowColor: const Color(0xFF4361ee).withOpacity(0.3),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.send, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Ajukan Cuti',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  @override
  void dispose() {
    _alasanController.dispose();
    super.dispose();
  }
}