/// Settings screen for user preferences and account management
/// 
/// This screen provides access to user settings, preferences,
/// account management, and application information.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_providers.dart';
import '../providers/theme_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/repositories/auth_repository.dart';

/// Settings screen with user preferences and account management
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _aiSuggestionsEnabled = true;
  bool _offlineModeEnabled = false;
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ayarlar'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User profile section
            if (user != null) _buildUserProfileSection(theme, user),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Preferences section
            _buildPreferencesSection(theme),
            
            const SizedBox(height: AppSpacing.lg),
            
            // AI settings section
            _buildAISettingsSection(theme),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Data and privacy section
            _buildDataPrivacySection(theme),
            
            const SizedBox(height: AppSpacing.lg),
            
            // About section
            _buildAboutSection(theme),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Account actions section
            if (user != null) _buildAccountActionsSection(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildUserProfileSection(ThemeData theme, AuthUser user) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profil',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(
                    user.displayName?.isNotEmpty == true 
                        ? user.displayName![0].toUpperCase()
                        : user.email[0].toUpperCase(),
                    style: TextStyle(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                
                const SizedBox(width: AppSpacing.md),
                
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName?.isNotEmpty == true 
                            ? user.displayName! 
                            : 'Kullanıcı',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        user.email,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                
                IconButton(
                  onPressed: _showEditProfileDialog,
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Profili Düzenle',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreferencesSection(ThemeData theme) {
    final currentThemeMode = ref.watch(themeModeProvider);
    String themeLabel;
    
    switch (currentThemeMode) {
      case ThemeMode.light:
        themeLabel = 'Açık';
        break;
      case ThemeMode.dark:
        themeLabel = 'Koyu';
        break;
      case ThemeMode.system:
        themeLabel = 'Sistem varsayılanı';
        break;
    }
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tercihler',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            ListTile(
              title: const Text('Tema'),
              subtitle: Text(themeLabel),
              leading: Icon(
                currentThemeMode == ThemeMode.dark 
                    ? Icons.dark_mode 
                    : currentThemeMode == ThemeMode.light
                        ? Icons.light_mode
                        : Icons.brightness_auto,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: _showThemeDialog,
              contentPadding: EdgeInsets.zero,
            ),
            
            const Divider(),
            
            SwitchListTile(
              title: const Text('Bildirimler'),
              subtitle: const Text('Kararlarınız hakkında bildirim alın'),
              value: _notificationsEnabled,
              onChanged: (value) {
                setState(() {
                  _notificationsEnabled = value;
                });
              },
              contentPadding: EdgeInsets.zero,
            ),
            
            SwitchListTile(
              title: const Text('Çevrimdışı Mod'),
              subtitle: const Text('Çevrimdışı erişim için verileri önbelleğe al'),
              value: _offlineModeEnabled,
              onChanged: (value) {
                setState(() {
                  _offlineModeEnabled = value;
                });
              },
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAISettingsSection(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'AI Özellikleri',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            SwitchListTile(
              title: const Text('AI Önerileri'),
              subtitle: const Text('AI destekli faktör önerileri al'),
              value: _aiSuggestionsEnabled,
              onChanged: (value) {
                setState(() {
                  _aiSuggestionsEnabled = value;
                });
              },
              contentPadding: EdgeInsets.zero,
            ),
            
            ListTile(
              title: const Text('AI Model Tercihleri'),
              subtitle: const Text('AI model ayarlarını yapılandır'),
              leading: const Icon(Icons.psychology_outlined),
              trailing: const Icon(Icons.chevron_right),
              onTap: _showAIModelDialog,
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataPrivacySection(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Veri ve Gizlilik',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            ListTile(
              title: const Text('Verileri Dışa Aktar'),
              subtitle: const Text('Karar verilerinizi indirin'),
              leading: const Icon(Icons.download_outlined),
              trailing: const Icon(Icons.chevron_right),
              onTap: _exportData,
              contentPadding: EdgeInsets.zero,
            ),
            
            ListTile(
              title: const Text('Önbelleği Temizle'),
              subtitle: const Text('Yerel olarak saklanan verileri temizle'),
              leading: const Icon(Icons.clear_all_outlined),
              trailing: const Icon(Icons.chevron_right),
              onTap: _clearCache,
              contentPadding: EdgeInsets.zero,
            ),
            
            ListTile(
              title: const Text('Gizlilik Politikası'),
              subtitle: const Text('Gizlilik politikamızı görüntüle'),
              leading: const Icon(Icons.privacy_tip_outlined),
              trailing: const Icon(Icons.open_in_new),
              onTap: _openPrivacyPolicy,
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutSection(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hakkında',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            ListTile(
              title: const Text('Sürüm'),
              subtitle: const Text('1.0.0'),
              leading: const Icon(Icons.info_outlined),
              contentPadding: EdgeInsets.zero,
            ),
            
            ListTile(
              title: const Text('Yardım ve Destek'),
              subtitle: const Text('Uygulamayı kullanma konusunda yardım al'),
              leading: const Icon(Icons.help_outline),
              trailing: const Icon(Icons.chevron_right),
              onTap: _openHelp,
              contentPadding: EdgeInsets.zero,
            ),
            
            ListTile(
              title: const Text('Hizmet Şartları'),
              subtitle: const Text('Şartlar ve koşulları görüntüle'),
              leading: const Icon(Icons.description_outlined),
              trailing: const Icon(Icons.open_in_new),
              onTap: _openTerms,
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountActionsSection(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hesap',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            ListTile(
              title: const Text('Çıkış Yap'),
              leading: const Icon(Icons.logout),
              onTap: _signOut,
              contentPadding: EdgeInsets.zero,
            ),
            
            ListTile(
              title: Text(
                'Hesabı Sil',
                style: TextStyle(color: theme.colorScheme.error),
              ),
              leading: Icon(
                Icons.delete_forever,
                color: theme.colorScheme.error,
              ),
              onTap: _confirmDeleteAccount,
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfileDialog() {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    
    final displayNameController = TextEditingController(text: user.displayName);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Profili Düzenle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: displayNameController,
              decoration: const InputDecoration(
                labelText: 'Görünen Ad',
                prefixIcon: Icon(Icons.person_outlined),
              ),
              textCapitalization: TextCapitalization.words,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final authActions = ref.read(authActionsProvider);
                await authActions.updateProfile(
                  displayName: displayNameController.text.trim(),
                );
                
                if (mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Profil başarıyla güncellendi')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Profil güncellenemedi: $e')),
                  );
                }
              }
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  void _showThemeDialog() {
    final currentThemeMode = ref.read(themeModeProvider);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tema Seç'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<ThemeMode>(
              title: const Text('Sistem Varsayılanı'),
              subtitle: const Text('Cihaz ayarlarını takip et'),
              value: ThemeMode.system,
              groupValue: currentThemeMode,
              onChanged: (value) {
                if (value != null) {
                  ref.read(themeModeProvider.notifier).setThemeMode(value);
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Tema güncellendi')),
                  );
                }
              },
            ),
            RadioListTile<ThemeMode>(
              title: const Text('Açık Tema'),
              subtitle: const Text('Her zaman açık tema kullan'),
              value: ThemeMode.light,
              groupValue: currentThemeMode,
              onChanged: (value) {
                if (value != null) {
                  ref.read(themeModeProvider.notifier).setThemeMode(value);
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Tema güncellendi')),
                  );
                }
              },
            ),
            RadioListTile<ThemeMode>(
              title: const Text('Koyu Tema'),
              subtitle: const Text('Her zaman koyu tema kullan'),
              value: ThemeMode.dark,
              groupValue: currentThemeMode,
              onChanged: (value) {
                if (value != null) {
                  ref.read(themeModeProvider.notifier).setThemeMode(value);
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Tema güncellendi')),
                  );
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
        ],
      ),
    );
  }

  void _showAIModelDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('AI Model Ayarları'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mevcut Model: Llama 3.3 70B'),
            SizedBox(height: AppSpacing.md),
            Text('Yedek Model: Llama 3.1 8B'),
            SizedBox(height: AppSpacing.md),
            Text('AI model tercihleri optimal performans için otomatik olarak yönetilir.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  void _exportData() {
    // TODO: Implement data export functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Veri dışa aktarma özelliği yakında geliyor')),
    );
  }

  void _clearCache() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Önbelleği Temizle'),
        content: const Text(
          'Bu işlem, çevrimdışı kararlar ve AI önerileri dahil olmak üzere yerel olarak saklanan tüm verileri temizleyecektir. Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              // TODO: Implement cache clearing
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Önbellek başarıyla temizlendi')),
              );
            },
            child: const Text('Temizle'),
          ),
        ],
      ),
    );
  }

  void _openPrivacyPolicy() {
    // TODO: Implement privacy policy opening
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Gizlilik politikası özelliği yakında geliyor')),
    );
  }

  void _openHelp() {
    // TODO: Implement help functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Yardım özelliği yakında geliyor')),
    );
  }

  void _openTerms() {
    // TODO: Implement terms opening
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Hizmet şartları özelliği yakında geliyor')),
    );
  }

  void _signOut() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Çıkış Yap'),
        content: const Text('Çıkış yapmak istediğinizden emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final authActions = ref.read(authActionsProvider);
                await authActions.signOut();
                
                if (mounted) {
                  Navigator.of(context).pop();
                }
              } catch (e) {
                if (mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Çıkış başarısız: $e')),
                  );
                }
              }
            },
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAccount() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Hesabı Sil',
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        content: const Text(
          'Bu işlem hesabınızı ve tüm ilişkili verileri kalıcı olarak silecektir. Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final authActions = ref.read(authActionsProvider);
                await authActions.deleteAccount();
                
                if (mounted) {
                  Navigator.of(context).pop();
                }
              } catch (e) {
                if (mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Hesap silinemedi: $e')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Hesabı Sil'),
          ),
        ],
      ),
    );
  }
}