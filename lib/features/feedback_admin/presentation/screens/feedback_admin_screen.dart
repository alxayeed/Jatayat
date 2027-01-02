import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/styles/app_colors.dart';
import '../../domain/entities/feedback_admin_item.dart';
import '../providers/feedback_admin_providers.dart';
import '../widgets/feedback_admin_auth_gate.dart';
import '../widgets/feedback_admin_map_panel.dart';

class FeedbackAdminScreen extends ConsumerStatefulWidget {
  const FeedbackAdminScreen({super.key});

  @override
  ConsumerState<FeedbackAdminScreen> createState() =>
      _FeedbackAdminScreenState();
}

class _FeedbackAdminScreenState extends ConsumerState<FeedbackAdminScreen> {
  String _searchQuery = '';
  FeedbackStatus? _statusFilter;
  String? _typeFilter;
  String? _selectedId;
  bool _revealEmails = false;

  @override
  void initState() {
    super.initState();
    // Always fetch latest reports when opening Feedback Hub so submissions
    // made in other tabs appear immediately without a manual Refresh click.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(feedbackAdminSessionProvider).isAuthenticated) {
        ref.read(feedbackAdminItemsProvider.notifier).refreshSilently();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(feedbackAdminSessionProvider);
    if (!session.isAuthenticated) {
      return const FeedbackAdminAuthGate();
    }

    final itemsAsync = ref.watch(feedbackAdminItemsProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Column(
        children: [
          _buildTopBar(context, session, theme, cs),
          Expanded(
            child: itemsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => _buildErrorState(err, theme, cs),
              data: (allItems) => _buildWorkspace(allItems, theme, cs),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    FeedbackAdminSession session,
    ThemeData theme,
    ColorScheme cs,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 20, 14),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(
          bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.35)),
        ),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Feedback Hub',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    session.displayIdentity ?? 'Admin',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Spacer(),
          FilterChip(
            selected: _revealEmails,
            onSelected: (v) => setState(() => _revealEmails = v),
            avatar: Icon(
              _revealEmails ? Icons.visibility : Icons.visibility_off,
              size: 16,
            ),
            label: Text(_revealEmails ? 'Emails visible' : 'Emails masked'),
          ),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            onPressed: () =>
                ref.read(feedbackAdminItemsProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Refresh'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: () =>
                ref.read(feedbackAdminSessionProvider.notifier).signOut(),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(Object err, ThemeData theme, ColorScheme cs) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off_rounded, size: 42, color: cs.error),
                const SizedBox(height: 14),
                Text(
                  'Could not load feedback queue',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$err',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () =>
                      ref.read(feedbackAdminItemsProvider.notifier).refresh(),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Try Again'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWorkspace(
    List<FeedbackAdminItem> allItems,
    ThemeData theme,
    ColorScheme cs,
  ) {
    final openCount =
        allItems.where((i) => i.status == FeedbackStatus.open).length;
    final reviewCount =
        allItems.where((i) => i.status == FeedbackStatus.inReview).length;
    final fixedCount =
        allItems.where((i) => i.status == FeedbackStatus.fixed).length;
    final archivedCount =
        allItems.where((i) => i.status == FeedbackStatus.archived).length;
    final shotCount = allItems.where((i) => i.hasScreenshot).length;

    final filtered = allItems.where((item) {
      if (_statusFilter != null && item.status != _statusFilter) return false;
      if (_typeFilter != null && item.type != _typeFilter) return false;
      final q = _searchQuery.trim().toLowerCase();
      if (q.isNotEmpty) {
        final haystack = [
          item.routeCode,
          item.routeNameEn,
          item.routeNameBn,
          item.stopNameEn,
          item.stopNameBn,
          item.note,
          item.typeLabel,
          item.region,
          item.sourceScreen,
        ].whereType<String>().join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList(growable: false);

    FeedbackAdminItem? selected;
    if (filtered.isNotEmpty) {
      selected = filtered.firstWhere(
        (i) => i.id == _selectedId,
        orElse: () => filtered.first,
      );
    }

    return Column(
      children: [
        // KPI Strip
        Container(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _KpiChip(
                  label: 'Total',
                  count: allItems.length,
                  active: _statusFilter == null,
                  onTap: () => setState(() => _statusFilter = null),
                ),
                const SizedBox(width: 10),
                _KpiChip(
                  label: 'Open',
                  count: openCount,
                  accent: const Color(0xFFD97706),
                  active: _statusFilter == FeedbackStatus.open,
                  onTap: () => setState(
                    () => _statusFilter =
                        _statusFilter == FeedbackStatus.open
                            ? null
                            : FeedbackStatus.open,
                  ),
                ),
                const SizedBox(width: 10),
                _KpiChip(
                  label: 'In Review',
                  count: reviewCount,
                  accent: const Color(0xFF2563EB),
                  active: _statusFilter == FeedbackStatus.inReview,
                  onTap: () => setState(
                    () => _statusFilter =
                        _statusFilter == FeedbackStatus.inReview
                            ? null
                            : FeedbackStatus.inReview,
                  ),
                ),
                const SizedBox(width: 10),
                _KpiChip(
                  label: 'Fixed',
                  count: fixedCount,
                  accent: AppColors.success,
                  active: _statusFilter == FeedbackStatus.fixed,
                  onTap: () => setState(
                    () => _statusFilter =
                        _statusFilter == FeedbackStatus.fixed
                            ? null
                            : FeedbackStatus.fixed,
                  ),
                ),
                const SizedBox(width: 10),
                _KpiChip(
                  label: 'Archived',
                  count: archivedCount,
                  accent: const Color(0xFF475569),
                  active: _statusFilter == FeedbackStatus.archived,
                  onTap: () => setState(
                    () => _statusFilter =
                        _statusFilter == FeedbackStatus.archived
                            ? null
                            : FeedbackStatus.archived,
                  ),
                ),
                const SizedBox(width: 10),
                _KpiChip(
                  label: 'With Shot',
                  count: shotCount,
                  accent: AppColors.secondary,
                  active: false,
                  onTap: null,
                ),
              ],
            ),
          ),
        ),

        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 820;
              final listPane = _buildListPane(filtered, selected, theme, cs);
              final detailPane = selected == null
                  ? Center(
                      child: Text(
                        'No feedback reports match your current filters.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    )
                  : _FeedbackDetailPane(
                      key: ValueKey('detail-${selected.id}'),
                      item: selected,
                      revealEmails: _revealEmails,
                    );

              if (!isWide) {
                return ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    SizedBox(height: 300, child: listPane),
                    const SizedBox(height: 16),
                    detailPane,
                  ],
                );
              }

              return Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 356, child: listPane),
                    const SizedBox(width: 20),
                    Expanded(child: detailPane),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildListPane(
    List<FeedbackAdminItem> items,
    FeedbackAdminItem? selected,
    ThemeData theme,
    ColorScheme cs,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Column(
              children: [
                TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Search route, stop, note…',
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  initialValue: _typeFilter,
                  isDense: true,
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('All categories')),
                    DropdownMenuItem(
                      value: 'wrong_route_path',
                      child: Text('Wrong Route Path'),
                    ),
                    DropdownMenuItem(
                      value: 'wrong_stop_location',
                      child: Text('Wrong Stop Pin'),
                    ),
                    DropdownMenuItem(
                      value: 'missing_stop',
                      child: Text('Missing Stop'),
                    ),
                    DropdownMenuItem(
                      value: 'wrong_fare_or_proof',
                      child: Text('Wrong Fare / Proof'),
                    ),
                    DropdownMenuItem(value: 'other', child: Text('Other')),
                  ],
                  onChanged: (v) => setState(() => _typeFilter = v),
                ),
              ],
            ),
          ),
          Divider(color: cs.outlineVariant.withValues(alpha: 0.3), height: 1),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Text(
                      'Empty queue',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(8),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final isSelected = selected?.id == item.id;
                      return _FeedbackListTile(
                        item: item,
                        selected: isSelected,
                        onTap: () => setState(() => _selectedId = item.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _KpiChip extends StatelessWidget {
  final String label;
  final int count;
  final Color? accent;
  final bool active;
  final VoidCallback? onTap;

  const _KpiChip({
    required this.label,
    required this.count,
    required this.active,
    this.accent,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final tint = accent ?? AppColors.primary;
    return Expanded(
      child: Material(
        color: active ? tint.withValues(alpha: 0.14) : cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: active
                    ? tint.withValues(alpha: 0.65)
                    : cs.outlineVariant.withValues(alpha: 0.35),
                width: active ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                Text(
                  '$count',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: active ? tint : cs.onSurface,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedbackListTile extends StatelessWidget {
  final FeedbackAdminItem item;
  final bool selected;
  final VoidCallback onTap;

  const _FeedbackListTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final statusColor = _statusColor(item.status);
    final title = item.routeCode != null
        ? '${item.routeCode} • ${item.typeLabel}'
        : item.typeLabel;
    final subtitle = (item.note?.trim().isNotEmpty ?? false)
        ? item.note!.trim()
        : (item.stopNameEn ?? item.routeNameEn ?? item.sourceScreen);

    return Material(
      color: selected
          ? AppColors.primary.withValues(alpha: 0.1)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.45)
                  : Colors.transparent,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _StatusBadge(status: item.status, color: statusColor),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Text(
                    item.region.toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (item.strokeCount > 0) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.gesture_rounded, size: 13, color: cs.error),
                    const SizedBox(width: 3),
                    Text(
                      '${item.strokeCount} stroke',
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                  if (item.hasScreenshot) ...[
                    const SizedBox(width: 8),
                    Icon(
                      Icons.image_outlined,
                      size: 13,
                      color: cs.onSurfaceVariant,
                    ),
                  ],
                  const Spacer(),
                  Text(
                    _relativeTime(item.createdAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedbackDetailPane extends ConsumerStatefulWidget {
  final FeedbackAdminItem item;
  final bool revealEmails;

  const _FeedbackDetailPane({
    super.key,
    required this.item,
    required this.revealEmails,
  });

  @override
  ConsumerState<_FeedbackDetailPane> createState() =>
      _FeedbackDetailPaneState();
}

class _FeedbackDetailPaneState extends ConsumerState<_FeedbackDetailPane> {
  late FeedbackStatus _status;
  late TextEditingController _noteController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _status = widget.item.status;
    _noteController =
        TextEditingController(text: widget.item.resolutionNote ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(feedbackAdminItemsProvider.notifier).updateStatus(
            id: widget.item.id,
            status: _status,
            resolutionNote: _noteController.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Updated status to ${_status.label}.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update feedback: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final item = widget.item;
    final screenshotUrlAsync = item.hasScreenshot
        ? ref.watch(feedbackAdminScreenshotUrlProvider(item.screenshotPath!))
        : null;

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          // Header
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (item.routeCode != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.routeCode!,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        item.typeLabel,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (item.routeNameEn != null) item.routeNameEn!,
                      item.region.toUpperCase(),
                      'from ${item.sourceScreen}',
                      _relativeTime(item.createdAt),
                    ].join(' • '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _StatusBadge(
                    status: item.status,
                    color: _statusColor(item.status),
                  ),
                  if (item.routeId != null) ...[
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      onPressed: () {
                        final code = Uri.encodeQueryComponent(
                          item.routeCode ?? 'Route',
                        );
                        context.push(
                          '${AppRoutes.routeDetails}/${item.routeId}?code=$code',
                        );
                      },
                      icon: const Icon(Icons.alt_route_rounded, size: 17),
                      label: const Text('Open Route'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),

          // Conditional Spatial Map (only for geographic feedback types!)
          if (item.isSpatial) ...[
            const SizedBox(height: 18),
            FeedbackAdminMapPanel(item: item),
          ],

          // Commuter Note
          if (item.note?.trim().isNotEmpty ?? false) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Commuter Note',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(item.note!.trim(), style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],

          // Metadata Grid
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (item.stopNameEn != null || item.stopNameBn != null)
                _MetaCard(
                  label: 'Flagged Stop',
                  value:
                      '${item.stopNameEn ?? item.stopNameBn}${item.affectedRoutes > 0 ? ' (${item.affectedRoutes} routes)' : ''}',
                ),
              if (item.afterStopNameEn != null)
                _MetaCard(
                  label: 'After Stop',
                  value: item.afterStopNameEn!,
                ),
              if (item.suggestedNameEn != null || item.suggestedNameBn != null)
                _MetaCard(
                  label: 'Suggested Name',
                  value: [item.suggestedNameEn, item.suggestedNameBn]
                      .whereType<String>()
                      .where((s) => s.isNotEmpty)
                      .join(' / '),
                ),
              if (item.busOperator != null)
                _MetaCard(label: 'Bus Operator', value: item.busOperator!),
              if (item.pointCount > 0)
                _MetaCard(
                  label: 'Drawn Geometry',
                  value: '${item.strokeCount} stroke(s), ${item.pointCount} pts',
                ),
              if (item.appVersion != null)
                _MetaCard(label: 'App Version', value: item.appVersion!),
              if (item.contactEmail?.isNotEmpty == true)
                _MetaCard(
                  label: 'Contact Email',
                  value: widget.revealEmails
                      ? item.contactEmail!
                      : item.maskedEmail,
                ),
            ],
          ),

          // Screenshot Viewer
          if (screenshotUrlAsync != null) ...[
            const SizedBox(height: 20),
            Text(
              'Attached Screenshot',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            screenshotUrlAsync.when(
              loading: () => Container(
                height: 180,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const CircularProgressIndicator(),
              ),
              error: (_, _) => _missingScreenshotBox(theme, cs),
              data: (url) {
                if (url == null) return _missingScreenshotBox(theme, cs);
                return ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () => showDialog(
                      context: context,
                      builder: (ctx) => Dialog(
                        insetPadding: const EdgeInsets.all(24),
                        child: Stack(
                          children: [
                            InteractiveViewer(
                              child: Image.network(url, fit: BoxFit.contain),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: IconButton.filled(
                                onPressed: () => Navigator.pop(ctx),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 340),
                      child: Image.network(
                        url,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) =>
                            _missingScreenshotBox(theme, cs),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],

          // Triage Controls
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Triage & Resolution',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 200,
                      child: DropdownButtonFormField<FeedbackStatus>(
                        initialValue: _status,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          isDense: true,
                        ),
                        items: FeedbackStatus.values
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(s.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _status = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _noteController,
                        minLines: 1,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Resolution Note',
                          hintText: 'Summarize what was fixed or verified…',
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Save Changes'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _missingScreenshotBox(ThemeData theme, ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.broken_image_outlined, color: cs.onSurfaceVariant),
          const SizedBox(width: 10),
          Text(
            'Screenshot file unavailable in storage.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaCard extends StatelessWidget {
  final String label;
  final String value;

  const _MetaCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 160, maxWidth: 320),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final FeedbackStatus status;
  final Color color;

  const _StatusBadge({required this.status, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

Color _statusColor(FeedbackStatus status) {
  switch (status) {
    case FeedbackStatus.open:
      return const Color(0xFFD97706);
    case FeedbackStatus.inReview:
      return const Color(0xFF2563EB);
    case FeedbackStatus.fixed:
      return AppColors.success;
    case FeedbackStatus.archived:
      return const Color(0xFF475569);
    case FeedbackStatus.wontFix:
      return const Color(0xFF6B7280);
    case FeedbackStatus.duplicate:
      return const Color(0xFF7C3AED);
  }
}

String _relativeTime(DateTime? dt) {
  if (dt == null) return '';
  final diff = DateTime.now().difference(dt.toLocal());
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 30) return '${diff.inDays}d ago';
  return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}
