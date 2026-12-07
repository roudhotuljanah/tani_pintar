import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../providers/auth_provider.dart';
import '../../providers/detection_provider.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = context.read<AuthProvider>().user?.userId ?? 'guest';
      context.read<DetectionProvider>().loadHistory(userId);
    });
  }

  void _goBackToHome() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DetectionProvider>();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _goBackToHome();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Riwayat Deteksi'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _goBackToHome,
          ),
        ),
        body: provider.history.isEmpty
            ? Center(
                child: Text('Belum ada riwayat deteksi.', style: AppTextStyles.body),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: provider.history.length,
                itemBuilder: (context, index) {
                  final item = provider.history[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(item.imagePath),
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 50,
                            height: 50,
                            color: Colors.grey.shade300,
                            child: const Icon(Icons.grass),
                          ),
                        ),
                      ),
                      title: Text(item.diseaseName, style: AppTextStyles.heading3),
                      subtitle: Text(
                          'Confidence: ${(item.confidence * 100).toStringAsFixed(0)}%'),
                      trailing: const Icon(Icons.arrow_forward_ios,
                          size: 16, color: AppColors.primary),
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          AppRoutes.result,
                          arguments: item,
                        );
                      },
                    ),
                  );
                },
              ),
      ),
    );
  }
}