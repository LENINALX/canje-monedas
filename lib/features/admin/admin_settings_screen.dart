import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/app_colors.dart';

/// La conversión vigente está definida por el backend: 1 kg = 1 EcoCoin.
class AdminSettingsScreen extends StatelessWidget {
  const AdminSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.backgroundGray,
        appBar: AppBar(
          title: Text('Configuración de monedas',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
        ),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Text('Conversión por peso',
              style: GoogleFonts.nunito(
                  fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(
            'Los reciclajes se registran por kilogramos y las monedas se asignan al curso.',
            style: GoogleFonts.nunito(color: AppColors.mediumText),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(children: [
              const Icon(Icons.scale_rounded,
                  color: AppColors.primaryGreen, size: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('1 kilogramo',
                        style: GoogleFonts.nunito(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                    Text('equivale a 1 EcoCoin',
                        style: GoogleFonts.nunito(color: AppColors.mediumText)),
                  ],
                ),
              ),
              const Text('🪙', style: TextStyle(fontSize: 28)),
            ]),
          ),
          const SizedBox(height: 20),
          Text(
            'La equivalencia se aplica automáticamente al registrar cada reciclaje.',
            style: GoogleFonts.nunito(color: AppColors.mediumText),
          ),
        ]),
      );
}
