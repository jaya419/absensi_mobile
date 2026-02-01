import 'package:flutter/material.dart';

class PengajuanModel {
  final int id;
  final int userId;
  final String jenis;
  final String tanggalMulai;
  final String tanggalSelesai;
  final String alasan;
  final String? lampiran;
  final int durasi;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;

  PengajuanModel({
    required this.id,
    required this.userId,
    required this.jenis,
    required this.tanggalMulai,
    required this.tanggalSelesai,
    required this.alasan,
    this.lampiran,
    required this.durasi,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PengajuanModel.fromJson(Map<String, dynamic> json) {
    return PengajuanModel(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 0,
      jenis: json['jenis'] ?? '',
      tanggalMulai: json['tanggal_mulai'] ?? '',
      tanggalSelesai: json['tanggal_selesai'] ?? '',
      alasan: json['alasan'] ?? '',
      lampiran: json['lampiran'],
      durasi: json['durasi'] ?? 0,
      status: json['status'] ?? 'ditunda',
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toString()),
      updatedAt: DateTime.parse(json['updated_at'] ?? DateTime.now().toString()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'jenis': jenis,
      'tanggal_mulai': tanggalMulai,
      'tanggal_selesai': tanggalSelesai,
      'alasan': alasan,
      'lampiran': lampiran,
      'durasi': durasi,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  String get statusDisplay {
    switch (status) {
      case 'diterima':
        return 'Diterima';
      case 'ditolak':
        return 'Ditolak';
      case 'ditunda':
        return 'Ditunda';
      default:
        return status;
    }
  }

  Color get statusColor {
    switch (status) {
      case 'diterima':
        return const Color(0xFF10B981);
      case 'ditolak':
        return const Color(0xFFEF4444);
      case 'ditunda':
        return const Color(0xFFF59E0B);
      default:
        return Colors.grey;
    }
  }

  Color get statusBgColor {
    switch (status) {
      case 'diterima':
        return const Color(0xFFD1FAE5);
      case 'ditolak':
        return const Color(0xFFFEE2E2);
      case 'ditunda':
        return const Color(0xFFFEF3C7);
      default:
        return Colors.grey.shade100;
    }
  }
}