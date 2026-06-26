// lib/core/utils/permission_helper.dart
//
// Menangani request permission Bluetooth secara runtime.
// Android 12+ (API 31) wajib minta BLUETOOTH_CONNECT & BLUETOOTH_SCAN
// secara runtime, tidak cukup hanya di AndroidManifest.

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionHelper {
  PermissionHelper._();

  /// Minta semua permission Bluetooth yang diperlukan.
  /// Return true jika semua granted, false jika ada yang ditolak.
  static Future<bool> requestBluetoothPermissions() async {
    if (!Platform.isAndroid) return true;

    final permissions = <Permission>[
      Permission.bluetooth,
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.locationWhenInUse, // wajib untuk BT scan di Android < 12
    ];

    final results = await permissions.request();

    // Cek apakah semua granted
    final allGranted = results.values.every(
      (status) => status == PermissionStatus.granted,
    );

    return allGranted;
  }

  /// Cek status permission Bluetooth tanpa meminta
  static Future<bool> hasBluetoothPermissions() async {
    if (!Platform.isAndroid) return true;

    final btConnect = await Permission.bluetoothConnect.isGranted;
    final btScan = await Permission.bluetoothScan.isGranted;
    final location = await Permission.locationWhenInUse.isGranted;

    return btConnect && btScan && location;
  }

  /// Tampilkan dialog kalau user menolak permission
  static void showPermissionDeniedDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Permission Diperlukan'),
        content: const Text(
          'Akses Bluetooth diperlukan untuk mencetak struk.\n\n'
          'Buka Pengaturan Aplikasi dan aktifkan izin Bluetooth & Lokasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Nanti'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings(); // buka halaman settings app
            },
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
  }
}