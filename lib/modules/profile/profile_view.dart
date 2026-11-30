import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/constants/app_config.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/sheets.dart';
import '../../services/auth_service.dart';
import '../../services/demo_settings_service.dart';
import '../../services/favorites_service.dart';
import '../shell/shell_controller.dart';
import 'profile_controller.dart';

class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthService>();
    final favorites = Get.find<FavoritesService>();
    final demo = Get.find<DemoSettingsService>();
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Obx(() {
        final user = auth.user.value;
        return ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.xxl),
          children: [
            // ---- User
            AppCard(
              child: user == null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('You\'re browsing as a guest', style: text.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          'Browsing and speed tests work without an account. Sign in to save places, '
                          'get notifications and track your contributions.',
                          style: text.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        const FilledButton(onPressed: AppNav.signIn, child: Text('Sign in')),
                      ],
                    )
                  : Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: AppColors.navy,
                          child: Text(user.initials, style: text.titleMedium!.copyWith(color: Colors.white)),
                        ),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user.name, style: text.titleMedium),
                              Text(user.email, style: text.bodyMedium),
                              const SizedBox(height: 4),
                              Text('Preview account · stored on this device only', style: text.labelSmall),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),

            // ---- Activity
            _Section(
              title: 'Activity',
              children: [
                ListTile(
                  leading: const Icon(Icons.history),
                  title: const Text('Test contributions'),
                  subtitle: Text(
                    user == null
                        ? 'Sign in to track your tests'
                        : 'No submitted tests yet — submissions open once the backend is connected',
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.favorite_border),
                  title: const Text('Saved places'),
                  subtitle: Text(user == null ? 'Sign in to save places' : '${favorites.items.length} saved'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Get.find<ShellController>().select(AppTab.saved),
                ),
              ],
            ),
            // ---- Notifications
            if (user != null)
              _Section(
                title: 'Notifications',
                subtitle: 'Saved on this device until push is set up',
                children: [
                  SwitchListTile(
                    title: const Text('Rating changes for saved places'),
                    value: controller.notifySavedPlaces.value,
                    onChanged: controller.notifySavedPlaces.call,
                  ),
                  SwitchListTile(
                    title: const Text('Newly rated venues near me'),
                    value: controller.notifyNearbyVenues.value,
                    onChanged: controller.notifyNearbyVenues.call,
                  ),
                ],
              ),

            // ---- Preview settings
            _Section(
              title: 'Preview settings',
              subtitle: 'For reviewing the static build',
              children: [
                SwitchListTile(
                  title: const Text('Show sample data'),
                  subtitle: const Text('Off shows the real launch state: no measurements yet'),
                  value: demo.showSampleData.value,
                  onChanged: demo.showSampleData.call,
                ),
                SwitchListTile(
                  title: const Text('Simulate network errors'),
                  subtitle: const Text('Every data request fails, to review error states'),
                  value: demo.simulateErrors.value,
                  onChanged: demo.simulateErrors.call,
                ),
              ],
            ),

            // ---- About
            _Section(
              title: 'About',
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('How ratings work'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showHowRatingsWork(context),
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showPrivacy(context),
                ),
                const ListTile(
                  leading: Icon(Icons.tag),
                  title: Text('Version'),
                  trailing: Text('0.1.0 preview · ${AppConfig.environment}'),
                ),
              ],
            ),

            // ---- Account
            if (user != null)
              _Section(
                title: 'Account',
                children: [
                  ListTile(leading: const Icon(Icons.logout), title: const Text('Sign out'), onTap: auth.signOut),
                  ListTile(
                    leading: const Icon(Icons.delete_outline, color: AppColors.error),
                    title: Text('Delete account', style: text.bodyLarge!.copyWith(color: AppColors.error)),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Delete account'),
                        content: const Text(
                          'Account deletion will be available once accounts are connected to the WiFi India '
                          'backend. Preview accounts are never stored off this device — signing out removes it.',
                        ),
                        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
                      ),
                    ),
                  ),
                ],
              ),
          ],
        );
      }),
    );
  }

  void _showPrivacy(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        final text = Theme.of(context).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Privacy', style: text.titleLarge),
                const SizedBox(height: AppSpacing.md),
                for (final line in const [
                  'We never collect WiFi passwords.',
                  'We never store raw WiFi or device hardware (MAC) addresses.',
                  'Location is attached to a test only with your consent, to match it to a venue.',
                  'Device information is limited to what\'s needed to validate a test.',
                  'You can delete your account and contributions.',
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check, size: 18, color: AppColors.teal),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: Text(line, style: text.bodyMedium)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.subtitle});

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.xl, AppSpacing.xs, AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title.toUpperCase(), style: text.labelMedium),
              if (subtitle != null) Text(subtitle!, style: text.bodySmall),
            ],
          ),
        ),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(children: children),
        ),
      ],
    );
  }
}
