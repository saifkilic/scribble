import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/squig.dart';

/// The privacy promise, stated plainly. There is no network stack to describe.
class PrivacyView extends StatelessWidget {
  const PrivacyView({super.key});

  static const List<(IconData, String, String)> _points = [
    (
      Icons.wifi_off,
      'Nothing is uploaded',
      'Scribbl has no server, no sync and no network calls. The app requests camera and photo access only.',
    ),
    (
      Icons.person_off_outlined,
      'No account, no tracking',
      'There is no sign-in, no analytics SDK and no advertising identifier. Your scans cannot be tied to you.',
    ),
    (
      Icons.folder_outlined,
      'Stored only on this phone',
      'Pages, boards and stickers live in Scribbl\'s private app folder. Other apps cannot open them, and they are never added to your public gallery.',
    ),
    (
      Icons.delete_outline,
      'Deleting is real',
      'Settings → Delete everything removes every page, board, sticker and all progress from this device. There is no copy anywhere else.',
    ),
    (
      Icons.photo_outlined,
      'Sharing is your choice',
      'A PDF or sticker is only shared when you tap Share, and then only to the app you picked.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const Center(child: Squig(mood: SquigMood.happy, size: 84)),
          const SizedBox(height: 12),
          Text(
            AppConstants.privacyLine,
            textAlign: TextAlign.center,
            style: AppType.display(34),
          ),
          const SizedBox(height: 8),
          Text(
            'Scribbl is a scanner that works entirely offline. This page is the whole policy.',
            textAlign: TextAlign.center,
            style: AppType.body(14, color: context.col.secondary),
          ),
          const SizedBox(height: 20),
          for (final (icon, title, body) in _points)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 20, color: context.col.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: AppType.label()),
                          const SizedBox(height: 4),
                          Text(body, style: AppType.body(13, color: context.col.secondary)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
