import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import 'fleet_app_config.dart';
import 'fleet_onboarding_v3.dart' show FleetOnboardingV3;

export 'fleet_onboarding_v3.dart';

/// App-localized entry point for Fleet Onboarding v3 (3 concise slides).
class FleetOnboardingScreen extends StatelessWidget {
  const FleetOnboardingScreen({
    super.key,
    required this.config,
    this.slides,
    this.onComplete,
  });

  final FleetAppConfig config;
  final List<FleetSlideItem>? slides;
  final Future<void> Function()? onComplete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final icons = config.slideIcons;
    IconData? iconAt(int i) => i < icons.length ? icons[i] : null;
    final resolvedSlides = slides ??
        [
          FleetSlideItem(
            headline: l10n.onbSlide1Title,
            subtext: l10n.onbSlide1Sub,
            icon: iconAt(0),
          ),
          FleetSlideItem(
            headline: l10n.onbSlide2Title,
            subtext: l10n.onbSlide2Sub,
            icon: iconAt(1),
          ),
          FleetSlideItem(
            headline: l10n.onbSlide3Title,
            subtext: l10n.onbSlide3Sub,
            icon: iconAt(2),
          ),
        ];

    return FleetOnboardingV3(
      config: config,
      slides: resolvedSlides,
      onComplete: onComplete,
      brandedSheet: false,
      appName: l10n.appTitle,
      skipLabel: l10n.onbSkip,
      nextLabel: l10n.onbNext,
      getStartedLabel: l10n.onbGetStarted,
    );
  }
}
