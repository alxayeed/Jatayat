import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/styles/app_colors.dart';
import '../../domain/entities/feedback_submission.dart';

/// Opens the guided feedback type picker bottom sheet pre-filled with [ctx].
Future<void> showReportFixSheet(
  BuildContext context,
  FeedbackContext feedbackContext,
) async {
  if (feedbackContext.initialType != null) {
    await context.push(
      AppRoutes.feedbackReport,
      extra: (context: feedbackContext, type: feedbackContext.initialType!),
    );
    return;
  }

  final selected = await showModalBottomSheet<FeedbackType>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => _FeedbackTypePickerSheet(
      feedbackContext: feedbackContext,
    ),
  );

  if (selected == null || !context.mounted) return;
  await context.push(
    AppRoutes.feedbackReport,
    extra: (context: feedbackContext, type: selected),
  );
}

/// Compact inline card inviting commuters to report missing stops, misplaced
/// pins, or wrong paths directly from a route or fare details screen.
class ReportFixCard extends StatelessWidget {
  final FeedbackContext feedbackContext;

  const ReportFixCard({super.key, required this.feedbackContext});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => showReportFixSheet(context, feedbackContext),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.8),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF2E2712)
                      : AppColors.tertiaryFixed.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.edit_location_alt_rounded,
                  size: 18,
                  color: isDark ? AppColors.tertiaryFixed : AppColors.tertiary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isBn ? 'ভুল দেখছেন? সংশোধনের পরামর্শ দিন' : 'See something wrong? Report a fix',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontFamily: isBn ? 'HindSiliguri' : null,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isBn
                          ? 'মিসিং স্টপ, ভুল পিন বা রাস্তার পথ এঁকে পাঠান'
                          : 'Mark a missing stop, move a pin, or draw the right path',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: isBn ? 'HindSiliguri' : null,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedbackTypePickerSheet extends StatelessWidget {
  final FeedbackContext feedbackContext;

  const _FeedbackTypePickerSheet({required this.feedbackContext});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    final hasStops = feedbackContext.routeStops.isNotEmpty;
    final hasAnyCapture = feedbackContext.preCapturedScreenshot != null;
    final isRouteExplorerCapture =
        hasAnyCapture && feedbackContext.sourceScreen == 'route_explorer';
    final hasScreenCapture =
        hasAnyCapture && !feedbackContext.hasRouteContext;

    final options = <({
      FeedbackType type,
      IconData icon,
      String title,
      String subtitle,
      Color accent,
    })>[
      if (isRouteExplorerCapture)
        (
          type: FeedbackType.other,
          icon: Icons.draw_rounded,
          title: isBn ? 'এই স্ক্রিনেই দাগ দিয়ে জানান' : 'Mark issue on this screen',
          subtitle: isBn
              ? 'বর্তমান ম্যাপ ও রুট ভিউ ঠিক রেখেই দাগ দিয়ে রিপোর্ট করুন'
              : 'Highlight directly on this exact map view without reloading',
          accent: Colors.deepOrange,
        ),
      (
        type: FeedbackType.missingStop,
        icon: Icons.add_location_alt_rounded,
        title: isBn ? 'মিসিং স্টপেজ' : 'Missing stop',
        subtitle: isBn
            ? 'ম্যাপে জায়গা চিহ্নিত করে স্টপের নাম লিখুন'
            : 'Point where it is on the map and add its name',
        accent: AppColors.success,
      ),
      if (!hasScreenCapture && hasStops)
        (
          type: FeedbackType.wrongStopLocation,
          icon: Icons.wrong_location_rounded,
          title: isBn ? 'স্টপের ভুল লোকেশন' : 'Wrong stop location',
          subtitle: isBn
              ? 'স্টপটি নির্বাচন করে সঠিক জায়গায় পিন নিন'
              : 'Pick the stop and move the pin to the right spot',
          accent: AppColors.tertiary,
        ),
      if (!hasScreenCapture &&
          (feedbackContext.sourceScreen != 'route_explorer' ||
              feedbackContext.hasRouteContext))
        (
          type: FeedbackType.wrongRoutePath,
          icon: Icons.gesture_rounded,
          title: isBn ? 'ভুল রাস্তার পথ' : 'Wrong road path',
          subtitle: isBn
              ? 'ম্যাপের উপর আঙুল দিয়ে সঠিক পথ এঁকে দেখান'
              : 'Draw the correct bus path directly on the map',
          accent: Colors.deepOrange,
        ),
      (
        type: FeedbackType.wrongFareOrProof,
        icon: Icons.receipt_long_rounded,
        title: isBn ? 'ভাড়া বা রুট তথ্য ভুল' : 'Wrong fare or route info',
        subtitle: hasAnyCapture
            ? (isBn
                ? 'ক্যাপচার করা স্ক্রিনে দাগ দিয়ে ভুল ভাড়া বা তথ্য জানান'
                : 'Highlight the mismatched fare or route info on this screen')
            : (isBn
                ? 'ভাড়া, স্টপের ক্রম বা বাসের তথ্য জানান'
                : 'Flag mismatched fare, stop order, or route details'),
        accent: theme.colorScheme.primary,
      ),
      if (!isRouteExplorerCapture)
        (
          type: FeedbackType.other,
          icon: hasScreenCapture
              ? Icons.draw_rounded
              : Icons.chat_bubble_outline_rounded,
          title: isBn ? 'অন্যান্য মতামত' : 'Other suggestion',
          subtitle: hasScreenCapture
              ? (isBn
                  ? 'স্ক্রিনশটে দাগ দিয়ে বা লিখে যেকোনো পরামর্শ জানান'
                  : 'Highlight this screen or share any idea or issue')
              : (isBn
                  ? 'যেকোনো পরামর্শ বা সমস্যার কথা লিখুন'
                  : 'Share any idea or issue with us'),
          accent: hasScreenCapture
              ? Colors.deepOrange
              : theme.colorScheme.onSurfaceVariant,
        ),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isBn ? 'কী সংশোধন করতে চান?' : 'What would you like to fix?',
              style: theme.textTheme.titleLarge?.copyWith(
                fontFamily: isBn ? 'HindSiliguri' : null,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (feedbackContext.routeCode != null) ...[
              const SizedBox(height: 4),
              Text(
                '${feedbackContext.routeCode} • ${isBn ? (feedbackContext.routeNameBn ?? '') : (feedbackContext.routeNameEn ?? feedbackContext.routeNameBn ?? '')}',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: isBn ? 'HindSiliguri' : null,
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),
            for (final opt in options) ...[
              Material(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.of(context).pop(opt.type),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: opt.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(opt.icon, color: opt.accent, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                opt.title,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontFamily: isBn ? 'HindSiliguri' : null,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                opt.subtitle,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontFamily: isBn ? 'HindSiliguri' : null,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}
