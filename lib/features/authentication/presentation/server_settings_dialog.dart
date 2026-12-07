import 'package:flutter/material.dart';
import '../../../core/app_scope.dart';
import '../../../core/constants/api_constants.dart';

/// Dialog untuk mengatur alamat URL server backend ASP.NET Core.
Future<void> showServerSettingsDialog(BuildContext context) async {
  final deps = StockroomScope.of(context);
  final controller = TextEditingController(text: deps.apiClient.baseUrl);

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Pengaturan Server API'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan alamat dasar API ASP.NET Core (contoh: http://10.0.2.2:5080 untuk emulator Android atau IP komputer Anda).',
              style: TextStyle(fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'URL Base API',
                hintText: 'http://10.0.2.2:5080',
                prefixIcon: Icon(Icons.dns_outlined),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ActionChip(
                  label: const Text('Emulator (10.0.2.2)', style: TextStyle(fontSize: 11)),
                  onPressed: () => controller.text = 'http://10.0.2.2:5080',
                ),
                ActionChip(
                  label: const Text('Localhost', style: TextStyle(fontSize: 11)),
                  onPressed: () => controller.text = 'http://localhost:5080',
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            controller.text = ApiConstants.defaultBaseUrl;
          },
          child: const Text('Reset Default'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () async {
            final url = controller.text.trim();
            if (url.isNotEmpty) {
              deps.apiClient.updateBaseUrl(url);
              await deps.preferences.saveApiUrl(url);
            }
            if (dialogContext.mounted) Navigator.pop(dialogContext);
          },
          child: const Text('Simpan'),
        ),
      ],
    ),
  );

  controller.dispose();
}
