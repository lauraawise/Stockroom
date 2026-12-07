import 'package:flutter/material.dart';
import '../../../core/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/section_panel.dart';
import '../../authentication/presentation/server_settings_dialog.dart';

/// Halaman profil pengguna, ubah kata sandi, preferensi tema, dan logout.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _showEditProfileDialog(BuildContext context) async {
    final deps = StockroomScope.of(context);
    final user = deps.auth.user;
    if (user == null) return;

    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: user.fullName);
    final emailCtrl = TextEditingController(text: user.email);
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Profil'),
          content: SizedBox(
            width: 400,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    validator: (v) => AppValidators.requiredField(v, 'Nama lengkap'),
                    decoration: const InputDecoration(labelText: 'Nama lengkap'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailCtrl,
                    validator: AppValidators.email,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        await deps.auth.updateProfile(
                          fullName: nameCtrl.text.trim(),
                          email: emailCtrl.text.trim(),
                        );
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Profil berhasil diperbarui.')),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => saving = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(e.toString())));
                        }
                      }
                    },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    emailCtrl.dispose();
  }

  Future<void> _showChangePasswordDialog(BuildContext context) async {
    final deps = StockroomScope.of(context);
    final formKey = GlobalKey<FormState>();
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Ubah Kata Sandi'),
          content: SizedBox(
            width: 400,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: currentCtrl,
                    obscureText: true,
                    validator: (v) => AppValidators.requiredField(v, 'Kata sandi saat ini'),
                    decoration: const InputDecoration(labelText: 'Kata sandi saat ini'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: newCtrl,
                    obscureText: true,
                    validator: AppValidators.password,
                    decoration: const InputDecoration(labelText: 'Kata sandi baru'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        await deps.auth.changePassword(
                          currentPassword: currentCtrl.text,
                          newPassword: newCtrl.text,
                        );
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Kata sandi berhasil diubah.')),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => saving = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(e.toString())));
                        }
                      }
                    },
              child: const Text('Perbarui'),
            ),
          ],
        ),
      ),
    );

    currentCtrl.dispose();
    newCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = StockroomScope.of(context);
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([deps.auth, deps.preferences]),
      builder: (context, _) {
        final user = deps.auth.user;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
          children: [
            Text(
              'Profil & Pengaturan',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Kelola informasi akun, keamanan, dan preferensi aplikasi.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            SectionPanel(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.accentSoft,
                    child: Text(
                      user?.avatarInitials ?? 'ST',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName ?? 'Pengguna',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? '-',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.accentSoft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Peran: ${user?.role ?? 'Staff'} • Bergabung ${user != null ? AppFormatters.shortDate(user.createdAt) : '-'}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionPanel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.person_outline_rounded),
                    title: const Text('Edit Profil'),
                    subtitle: const Text('Perbarui nama dan alamat email'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _showEditProfileDialog(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.lock_reset_rounded),
                    title: const Text('Ubah Kata Sandi'),
                    subtitle: const Text('Perbarui kata sandi keamanan akun'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _showChangePasswordDialog(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.palette_outlined),
                    title: const Text('Tema Tampilan'),
                    subtitle: Text(
                      switch (deps.preferences.themeMode) {
                        ThemeMode.light => 'Mode Terang',
                        ThemeMode.dark => 'Mode Gelap',
                        ThemeMode.system => 'Ikuti Sistem',
                      },
                    ),
                    trailing: DropdownButton<ThemeMode>(
                      value: deps.preferences.themeMode,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: ThemeMode.light, child: Text('Terang')),
                        DropdownMenuItem(value: ThemeMode.dark, child: Text('Gelap')),
                        DropdownMenuItem(value: ThemeMode.system, child: Text('Sistem')),
                      ],
                      onChanged: (mode) {
                        if (mode != null) deps.preferences.setThemeMode(mode);
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.dns_outlined),
                    title: const Text('Server API Backend'),
                    subtitle: Text(deps.apiClient.baseUrl),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showServerSettingsDialog(context),
                  ),
                  const Divider(height: 1),
                  const ListTile(
                    leading: Icon(Icons.info_outline_rounded),
                    title: Text('Tentang Stockroom'),
                    subtitle: Text('Versi 1.0.0 • Flutter + ASP.NET Core + SQL Server'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () async {
                final confirmed = await showConfirmDialog(
                  context,
                  title: 'Keluar dari Stockroom?',
                  message: 'Anda perlu masuk kembali untuk mengakses data inventaris.',
                  confirmLabel: 'Keluar',
                  isDestructive: true,
                );
                if (confirmed) {
                  await deps.auth.logout();
                }
              },
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Keluar'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
              ),
            ),
          ],
        );
      },
    );
  }
}
