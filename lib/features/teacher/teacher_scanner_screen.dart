// lib/features/teacher/teacher_scanner_screen.dart
// Pantalla de escaneo QR para identificar estudiantes rápidamente
// Requrequiere agregar a pubspec.yaml: mobile_scanner: ^3.5.6
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../models/models.dart';
import '../../services/services.dart';

class TeacherScannerScreen extends StatefulWidget {
  final void Function(UserModel student) onStudentFound;
  const TeacherScannerScreen({super.key, required this.onStudentFound});

  @override
  State<TeacherScannerScreen> createState() => _TeacherScannerScreenState();
}

class _TeacherScannerScreenState extends State<TeacherScannerScreen> {
  final _backendService = BackendService();
  final _searchController =
      TextEditingController(); // Controlado de forma segura en el estado
  bool _isScanning = false;
  // Variable redefinida para solucionar los errores en las líneas 194 y 197

  @override
  void dispose() {
    _searchController.dispose(); // Liberamos memoria de forma correcta
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Escanear estudiante',
          style: GoogleFonts.nunito(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Stack(
        children: [
          // Área del scanner (placeholder - requiere mobile_scanner)
          Container(
            color: Colors.black87,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Visor del scanner
                  Container(
                    width: 260,
                    height: 260,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: AppColors.primaryGreen,
                        width: 3,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Center(
                      child: Text('📷', style: TextStyle(fontSize: 64)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Apunta al código QR del carnet\ndel estudiante',
                    style: GoogleFonts.nunito(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),

                  // Nota de instalación
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 32),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Text('⚠️', style: TextStyle(fontSize: 18)),
                            const SizedBox(width: 8),
                            Text(
                              'Integración QR',
                              style: GoogleFonts.nunito(
                                color: AppColors.warning,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Para activar el escáner QR, agrega al pubspec.yaml:\n\nmobile_scanner: ^3.5.6\n\nY configura los permisos de cámara.',
                          style: GoogleFonts.nunito(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom: búsqueda manual
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.85),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'O busca manualmente',
                    style: GoogleFonts.nunito(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildManualSearch(),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManualSearch() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            style: GoogleFonts.nunito(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Código del estudiante...',
              hintStyle: GoogleFonts.nunito(color: Colors.white38),
              filled: true,
              fillColor: Colors.white12,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        ElevatedButton(
          onPressed: () async {
            if (_searchController.text.isEmpty) return;
            setState(() => _isScanning = true);
            try {
              final students = await _backendService.searchStudents(
                _searchController.text,
              );

              // 🌟 Protección contra brechas asíncronas antes de usar context o widgets
              if (!mounted) return;

              if (students.isNotEmpty) {
                widget.onStudentFound(students.first);
                Navigator.pop(context);
              } else {}
            } catch (e) {
              if (mounted) {}
            } finally {
              if (mounted) {
                setState(() => _isScanning = false);
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryGreen,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _isScanning
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text('🔍', style: TextStyle(fontSize: 20)),
        ),
      ],
    );
  }
}
