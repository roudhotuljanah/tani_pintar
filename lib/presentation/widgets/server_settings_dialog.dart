import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/theme/app_colors.dart';
import '../../data/datasources/pocketbase_client.dart';
import '../controllers/preferences_controller.dart';
import 'ui_kit.dart';

/// Dialog untuk mengubah dan menguji alamat server PocketBase.
Future<void> showServerSettingsDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _ServerSettingsDialog(),
  );
}

class _ServerSettingsDialog extends StatefulWidget {
  const _ServerSettingsDialog();

  @override
  State<_ServerSettingsDialog> createState() => _ServerSettingsDialogState();
}

class _ServerSettingsDialogState extends State<_ServerSettingsDialog> {
  late final TextEditingController _ctrl;
  bool _testing = false;
  String? _result;
  bool _resultOk = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
        text: Get.find<PreferencesController>().serverUrl.value);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _normalize(String raw) {
    var v = raw.trim();
    if (v.isEmpty) v = PocketBaseClient.defaultBaseUrl;
    if (!v.startsWith('http://') && !v.startsWith('https://')) v = 'http://$v';
    while (v.endsWith('/')) {
      v = v.substring(0, v.length - 1);
    }
    return v;
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _result = null;
    });
    final api = PocketBaseClient.instance;
    final old = api.baseUrl;
    api.baseUrl = _normalize(_ctrl.text);
    final ok = await api.health();
    api.baseUrl = old;
    if (!mounted) return;
    setState(() {
      _testing = false;
      _resultOk = ok;
      _result = ok
          ? 'Terhubung ke server.'
          : 'Tidak bisa terhubung. Periksa alamat, Wi-Fi, dan pastikan PocketBase sedang berjalan.';
    });
  }

  Future<void> _save() async {
    await Get.find<PreferencesController>().setServerUrl(_ctrl.text);
    if (!mounted) return;
    Navigator.of(context).pop();
    showSnack(context, 'Alamat server disimpan.');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Alamat server', style: Tx.h2),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _ctrl,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: appInput(
                hint: 'http://192.168.1.10:8090',
                icon: Icons.dns_outlined,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Contoh alamat:\n'
              '• HP via kabel USB (adb reverse): http://127.0.0.1:8090\n'
              '• Emulator Android: http://10.0.2.2:8090\n'
              '• HP lewat Wi-Fi: http://IP-laptop:8090',
              style: Tx.small,
            ),
            if (_result != null) ...[
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _resultOk
                        ? Icons.check_circle_outline_rounded
                        : Icons.error_outline_rounded,
                    size: 18,
                    color: _resultOk ? AppColors.primary : AppColors.roseText,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _result!,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color:
                            _resultOk ? AppColors.primary : AppColors.roseText,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _testing ? null : _test,
          child: _testing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Tes koneksi'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _save,
          child: const Text('Simpan',
              style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
