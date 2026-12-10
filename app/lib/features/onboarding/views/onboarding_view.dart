import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/services/settings_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/squig.dart';

class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  final PageController _controller = PageController();
  int _page = 0;

  static const _cards = [
    (
      title: 'Scan anything. Clean it instantly.',
      body: 'Flatten pages and wipe away shadows in one tap.',
      icon: Icons.crop_free,
    ),
    (
      title: 'Doodle it. Sticker it. Replay it.',
      body: 'Turn drawings into stickers and watch your whiteboard change over time.',
      icon: Icons.auto_fix_high,
    ),
    (
      title: 'Everything stays on your phone.',
      body: 'No account. No cloud. No tracking.',
      icon: Icons.lock_outline,
    ),
  ];

  Future<void> _finish() async {
    await Get.find<SettingsService>().setOnboarded();
    Get.offAllNamed(AppRoutes.permission);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                child: Text('Skip', style: AppType.body(15, color: context.col.secondary)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _cards.length,
                onPageChanged: (index) => setState(() => _page = index),
                itemBuilder: (context, index) {
                  final card = _cards[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Column(
                      children: [
                        Expanded(
                          flex: 5,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 196,
                                  height: 196,
                                  decoration: BoxDecoration(
                                    color: context.col.card,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(card.icon, size: 84, color: context.col.primary),
                                ),
                                const SizedBox(height: 18),
                                if (index == 2)
                                  const Squig(mood: SquigMood.curious, size: 64),
                                if (index == 0)
                                  Text(
                                    'before  \u2192  after',
                                    style: AppType.caption(context.col.secondary),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          card.title,
                          textAlign: TextAlign.center,
                          style: AppType.display(30),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          card.body,
                          textAlign: TextAlign.center,
                          style: AppType.body(15, color: context.col.secondary),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _cards.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? context.col.accent : context.col.pill,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: PrimaryButton(
                label: _page == _cards.length - 1 ? "Let's scribble" : 'Next',
                onPressed: () {
                  if (_page == _cards.length - 1) {
                    _finish();
                  } else {
                    _controller.nextPage(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
