import 'dart:io';
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../data/models/detection_model.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;

    String diseaseName = 'Bercak Daun Cabai';
    String scientificName = 'Cercospora capsici';
    double confidence = 0.85;
    String? imagePath;
    String description =
        'Bercak daun Cercospora ditandai dengan adanya bercak melingkar berukuran kecil dengan bagian tengah berwarna abu-abu/putih dan pinggiran cokelat tua pada daun.';
    String organicRecommendation =
        'Gunakan ekstrak daun mimba atau semprotkan bio-fungisida berbahan aktif Trichoderma harzianum.';
    String chemicalRecommendation =
        'Semprotkan fungisida berbahan aktif mankozeb atau tembaga hidroksida sesuai dosis anjuran.';

    if (args is DetectionModel) {
      diseaseName = args.diseaseName;
      confidence = args.confidence;
      imagePath = args.imagePath;
    } else if (args is Map<String, dynamic>) {
      diseaseName = args['diseaseName'] ?? diseaseName;
      scientificName = args['scientificName'] ?? scientificName;
      confidence = (args['confidence'] as num?)?.toDouble() ?? confidence;
      imagePath = args['imagePath'];
      description = args['description'] ?? description;
      organicRecommendation = args['organicTreatment'] ?? organicRecommendation;
      chemicalRecommendation = args['chemicalTreatment'] ?? chemicalRecommendation;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Diagnosa'),
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Banner Gambar
            Container(
              height: 220,
              color: Colors.grey[200],
              child: imagePath != null && File(imagePath).existsSync()
                  ? Image.file(File(imagePath), fit: BoxFit.cover)
                  : const Center(
                      child: Icon(Icons.image, size: 80, color: Colors.grey),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nama Penyakit & Akurasi
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          diseaseName,
                          style: AppTextStyles.heading2,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${(confidence * 100).toStringAsFixed(1)}%',
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    scientificName,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontStyle: FontStyle.italic,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),

                  // Deskripsi
                  Text('Deskripsi Penyakit', style: AppTextStyles.heading3),
                  const SizedBox(height: 6),
                  Text(description, style: AppTextStyles.body),
                  const SizedBox(height: 16),

                  // Solusi Organik
                  Text('Penanganan Organik', style: AppTextStyles.heading3),
                  const SizedBox(height: 6),
                  Text(organicRecommendation, style: AppTextStyles.body),
                  const SizedBox(height: 16),

                  // Solusi Kimiawi
                  Text('Penanganan Kimiawi', style: AppTextStyles.heading3),
                  const SizedBox(height: 6),
                  Text(chemicalRecommendation, style: AppTextStyles.body),
                  const SizedBox(height: 24),

                  // Tombol Kembali
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Kembali ke Scan',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}