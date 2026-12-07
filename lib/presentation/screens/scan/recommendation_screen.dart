import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../data/models/disease_model.dart';

class RecommendationScreen extends StatelessWidget {
  final DiseaseModel disease;
  const RecommendationScreen({super.key, required this.disease});

  @override
  Widget build(BuildContext context) {
    final organik = disease.recommendations
        .where((r) => r.type == 'organik').toList();
    final kimiawi = disease.recommendations
        .where((r) => r.type == 'kimiawi').toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Rekomendasi')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(disease.diseaseName, style: AppTextStyles.heading2),
            const SizedBox(height: 8),
            Text(disease.cause, style: AppTextStyles.body),
            const SizedBox(height: 24),
            if (organik.isNotEmpty)
              _section('Penanganan Organik', organik, AppColors.primary),
            const SizedBox(height: 16),
            if (kimiawi.isNotEmpty)
              _section('Penanganan Kimiawi', kimiawi, AppColors.danger),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<RecommendationModel> items, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.heading3.copyWith(color: color)),
          const SizedBox(height: 12),
          ...items.map((r) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.check_circle, color: color, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(r.description, style: AppTextStyles.body)),
              ],
            ),
          )),
        ],
      ),
    );
  }
}