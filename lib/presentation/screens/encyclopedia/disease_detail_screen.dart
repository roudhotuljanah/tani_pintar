import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../data/models/disease_model.dart';

class DiseaseDetailScreen extends StatelessWidget {
  final DiseaseModel disease;
  const DiseaseDetailScreen({super.key, required this.disease});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Penyakit')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 180,
              decoration: BoxDecoration(
                color: AppColors.primaryLight.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.coronavirus, size: 80, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(disease.diseaseName, style: AppTextStyles.heading2),
            Text(disease.scientificName,
              style: AppTextStyles.bodySmall.copyWith(fontStyle: FontStyle.italic)),
            const SizedBox(height: 24),
            _section('Gejala', disease.symptoms),
            const SizedBox(height: 12),
            _section('Penyebab', disease.cause),
            const SizedBox(height: 12),
            if (disease.recommendations.isNotEmpty)
              _section('Rekomendasi',
                disease.recommendations.map((r) => '• ${r.description}').join('\n')),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, String content) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.heading3),
          const SizedBox(height: 8),
          Text(content, style: AppTextStyles.body),
        ],
      ),
    );
  }
}