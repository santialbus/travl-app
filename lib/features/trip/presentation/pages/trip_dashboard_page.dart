import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/offline_indicator.dart';
import '../../../../core/widgets/responsive_body.dart';
import '../providers/permissions_provider.dart';
import '../providers/users_provider.dart';
import '../widgets/member_avatar.dart';
import '../widgets/member_name_label.dart';
import '../../../../core/widgets/pulsing_dot.dart';
import '../providers/trip_provider.dart';
import '../../domain/entities/trip_entity.dart';
import 'timeline_page.dart';
import 'expenses_page.dart';
import 'checklist_page.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class TripDashboardPage extends ConsumerWidget {
  final String tripId;
  final bool isReadOnly;

  const TripDashboardPage(
      {super.key, required this.tripId, this.isReadOnly = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripAsync = ref.watch(tripStreamProvider(tripId));
    final authAsync = ref.watch(authStateProvider);

    return tripAsync.when(
      data: (trip) {
        return authAsync.when(
          data: (user) {
            if (user == null || !trip.isMember(user.id)) {
              return _TripAccessError(
                message: context.tr('trip_access_denied'),
              );
            }

            return _TripDashboardContent(trip: trip, isReadOnly: isReadOnly);
          },
          loading: () => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) => _TripAccessError(
            message: context.tr('failed_to_load_trip'),
          ),
        );
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => _TripAccessError(
        message: context.tr('failed_to_load_trip'),
      ),
    );
  }
}

class _TripAccessError extends StatelessWidget {
  final String message;

  const _TripAccessError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: AppColors.error),
            const SizedBox(height: 16),
            Text(message, style: AppTextStyles.h4, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/home'),
              child: Text(context.tr('go_back')),
            ),
          ],
        ),
      ),
    );
  }
}

class _TripDashboardContent extends ConsumerStatefulWidget {
  final TripEntity trip;
  final bool isReadOnly;

  const _TripDashboardContent({required this.trip, this.isReadOnly = false});

  @override
  ConsumerState<_TripDashboardContent> createState() =>
      _TripDashboardContentState();
}

class _TripDashboardContentState extends ConsumerState<_TripDashboardContent>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ✅ Añadir scroll controller
  late ScrollController _scrollController;
  bool _showTitle = false;

  void _onScroll() {
    // Mostrar título cuando el header se ha colapsado (~150px)
    final shouldShow = _scrollController.offset > 120;
    if (shouldShow != _showTitle) {
      setState(() => _showTitle = shouldShow);
    }
  }

  void _toggleCoHost(
    BuildContext rootContext,
    TripEntity trip,
    MemberEntity member,
  ) async {
    final newRole = member.isCoHost ? 'member' : 'cohost';
    final action = member.isCoHost ? 'removed as co-host' : 'made co-host';

    // 👉 feedback inmediato
    showTopSnackBar(rootContext, context.tr('updating_role'));

    try {
      await ref.read(tripControllerProvider.notifier).updateMemberRole(
            tripId: trip.id,
            userId: member.userId,
            newRole: newRole,
          );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('member_role_updated'))),
      );
    } catch (e) {
      showTopSnackBar(rootContext, context.tr('error_updating_role'));
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(effectiveLanguageCodeProvider);
    final trip =
        ref.watch(tripStreamProvider(widget.trip.id)).value ?? widget.trip;
    final isOngoing = AppDateUtils.isTripOngoing(trip.startDate, trip.endDate);
    final isUpcoming = AppDateUtils.isTripUpcoming(trip.startDate);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background(context),
        body: ResponsiveBody(
          child: NestedScrollView(
            controller: _scrollController,
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverAppBar(
                  pinned: true,
                  floating: false,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  backgroundColor: AppColors.background(context),
                  title: AnimatedOpacity(
                    opacity: _showTitle ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.trip.destination,
                          style: AppTextStyles.h4,
                        ),
                        const SizedBox(width: 8),
                        const OfflineIndicator(), // ✅
                      ],
                    ),
                  ),
                  centerTitle: true,
                  leading: IconButton(
                    icon: Icon(
                      Icons.arrow_back,
                      color: AppColors.textPrimary(context),
                    ),
                    onPressed: () => context.go('/home'),
                  ),
                  actions: [
                    if (!widget.isReadOnly) ...[
                      IconButton(
                        icon: Icon(
                          Icons.people_outline,
                          color: AppColors.textSecondary(context),
                        ),
                        onPressed: () =>
                            _showMembersSheet(context, widget.trip),
                      ),
                      if (trip.ownerId ==
                          ref.watch(authStateProvider).valueOrNull?.id)
                        IconButton(
                          key: const Key('share-itinerary-button'),
                          tooltip: context.tr('share_itinerary'),
                          icon: Icon(
                            Icons.public_outlined,
                            color: AppColors.textSecondary(context),
                          ),
                          onPressed: () => context.push(
                            '/trip/${trip.id}/share-preview',
                          ),
                        ),
                      if (ref.watch(canInviteMembersProvider(trip.id)))
                        IconButton(
                          icon: Icon(
                            Icons.ios_share_outlined,
                            color: AppColors.textSecondary(context),
                          ),
                          onPressed: () =>
                              _showInviteSheet(context, widget.trip.inviteCode),
                        ),
                    ],
                    const SizedBox(width: 4),
                  ],
                ),

                // Header content as sliver
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Status badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isOngoing
                                ? AppColors.primary.withValues(alpha: 0.15)
                                : isUpcoming
                                    ? AppColors.success.withValues(alpha: 0.15)
                                    : AppColors.surface(context),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isOngoing)
                                PulsingDot(color: AppColors.primary),
                              if (isOngoing) const SizedBox(width: 6),
                              Text(
                                isOngoing
                                    ? context.tr('ongoing')
                                    : isUpcoming
                                        ? context.tr('upcoming')
                                        : context.tr('past_trip'),
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: isOngoing
                                      ? AppColors.primary
                                      : isUpcoming
                                          ? AppColors.success
                                          : AppColors.textTertiary(context),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Destination
                        Text(
                          trip.destination,
                          style: AppTextStyles.h1.copyWith(
                            fontSize: 32,
                            letterSpacing: -0.5,
                          ),
                        ),

                        const SizedBox(height: 4),

                        // Trip name
                        Text(
                          trip.name,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary(context),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Info row
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 14,
                              color: AppColors.textTertiary(context),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              AppDateUtils.formatDateRange(
                                trip.startDate,
                                trip.endDate,
                              ),
                              style: AppTextStyles.bodySmall,
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.card(context),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${trip.numberOfDays} ${trip.numberOfDays == 1 ? context.tr('trip_day') : context.tr('trip_days')}',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.textSecondary(context),
                                ),
                              ),
                            ),
                            const Spacer(),
                            // Members
                            Icon(
                              Icons.people_outline,
                              size: 14,
                              color: AppColors.textTertiary(context),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${trip.members.length} ${trip.members.length == 1 ? context.tr('trip_member') : context.tr('trip_members')}',
                              style: AppTextStyles.bodySmall,
                            ),
                          ],
                        ),
                        if (!widget.isReadOnly &&
                            trip.ownerId ==
                                ref.watch(authStateProvider).valueOrNull?.id) ...[
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              key: const Key('share-itinerary-cta'),
                              onPressed: () => context.push(
                                '/trip/${trip.id}/share-preview',
                              ),
                              icon: const Icon(Icons.public_outlined, size: 18),
                              label: Text(context.tr('share_itinerary')),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Tabs — sin línea de separación
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _StickyTabBarDelegate(
                    TabBar(
                      controller: _tabController,
                      // Sin línea de separación
                      dividerColor: Colors.transparent,
                      indicatorColor: AppColors.primary,
                      indicatorWeight: 2,
                      indicatorSize: TabBarIndicatorSize.label,
                      labelColor: AppColors.textPrimary(context),
                      unselectedLabelColor: AppColors.textTertiary(context),
                      labelStyle: AppTextStyles.labelLarge,
                      unselectedLabelStyle: AppTextStyles.labelMedium,
                      tabs: [
                        Tab(text: context.tr('timeline')),
                        Tab(text: context.tr('expenses')),
                        Tab(text: context.tr('checklist')),
                      ],
                    ),
                    backgroundColor: AppColors.background(context),
                  ),
                ),
              ];
            },
            body: TabBarView(
              controller: _tabController,
              children: [
                // ✅ Consumer para obtener userId
                Consumer(
                  builder: (context, ref, _) {
                    final authAsync = ref.watch(authStateProvider);
                    final userId = authAsync.maybeWhen(
                      data: (user) => user?.id ?? '',
                      orElse: () => '',
                    );
                    return TimelinePage(
                      tripId: trip.id,
                      userId: userId,
                      isReadOnly: widget.isReadOnly,
                    );
                  },
                ),
                ExpensesPage(tripId: trip.id, isReadOnly: widget.isReadOnly),
                ChecklistPage(tripId: trip.id, isReadOnly: widget.isReadOnly),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMembersSheet(BuildContext context, TripEntity trip) {
    final rootContext = context;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final tripAsync = ref.watch(tripStreamProvider(trip.id));
          final tripData = tripAsync.value ?? trip;

          final currentMember = ref.watch(currentMemberProvider(trip.id));
          final isHost = currentMember?.isHost ?? false;

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.textTertiary(context),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Text(
                    '${context.tr('members_count')} (${tripData.members.length})',
                    style: AppTextStyles.h3,
                  ),

                  const SizedBox(height: 16),

                  ...tripData.members.map((member) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Consumer(
                                builder: (context, ref, _) {
                                  final nameAsync = ref
                                      .watch(userNameProvider(member.userId));
                                  final name = nameAsync.maybeWhen(
                                    data: (n) => n,
                                    orElse: () => '...',
                                  );
                                  return Row(
                                    children: [
                                      MemberAvatar(
                                        userId: member.userId,
                                        name: name,
                                        size: 44,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: MemberNameLabel(
                                          userId: member.userId,
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),

                            // Badge rol
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: member.isHost
                                    ? AppColors.primary.withValues(alpha: 0.15)
                                    : member.isCoHost
                                        ? AppColors.primary
                                            .withValues(alpha: 0.1)
                                        : AppColors.card(context),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                member.isHost
                                    ? '👑 ${context.tr('host')}'
                                    : member.isCoHost
                                        ? '🤝 ${context.tr('co_host')}'
                                        : context.tr('member'),
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: member.isHost || member.isCoHost
                                      ? AppColors.primary
                                      : AppColors.textSecondary(context),
                                ),
                              ),
                            ),

                            // Toggle co-host
                            if (isHost && !member.isHost) ...[
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () {
                                  _toggleCoHost(rootContext, tripData, member);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: member.isCoHost
                                        ? AppColors.primary
                                            .withValues(alpha: 0.15)
                                        : AppColors.card(context),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: member.isCoHost
                                          ? AppColors.primary
                                          : AppColors.borderColor(context),
                                    ),
                                  ),
                                  child: Text(
                                    member.isCoHost
                                        ? '✓ ${context.tr('co_host')}'
                                        : context.tr('make_co_host'),
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: member.isCoHost
                                          ? AppColors.primary
                                          : AppColors.textTertiary(context),
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      )),

                  if (ref.watch(canInviteMembersProvider(trip.id))) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _showInviteSheet(context, tripData.inviteCode);
                        },
                        icon: const Icon(Icons.person_add_outlined),
                        label: Text(context.tr('invite_someone')),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void showTopSnackBar(BuildContext context, String message) {
    final overlay = Overlay.of(context);
    final overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: 60,
        left: 16,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.success,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 10,
                )
              ],
            ),
            child: Text(
              message,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
      ),
    );

    overlay.insert(overlayEntry);

    Future.delayed(const Duration(seconds: 2), () {
      overlayEntry.remove();
    });
  }

  void _showInviteSheet(BuildContext context, String inviteCode) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textTertiary(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            const SizedBox(height: 24),

            Text(context.tr('invite_friends'), style: AppTextStyles.h3),

            const SizedBox(height: 24),

            // QR
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: QrImageView(
                data: inviteCode,
                version: QrVersions.auto,
                size: 160,
                semanticsLabel: context.tr('invite_qr_label'),
              ),
            ),

            const SizedBox(height: 20),

            // Invite code
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.card(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  inviteCode,
                  style: AppTextStyles.h4.copyWith(
                    color: AppColors.primary,
                    letterSpacing: 3,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () => Share.share(
                  context.tr(
                    'share_trip_message',
                    params: {'code': inviteCode},
                  ),
                ),
                icon: const Icon(Icons.share),
                label: Text(context.tr('share_invite_code')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Sticky tab bar sin línea separadora
class _StickyTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color backgroundColor;

  _StickyTabBarDelegate(this.tabBar, {required this.backgroundColor});

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: backgroundColor,
      child: tabBar,
    );
  }

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  bool shouldRebuild(_StickyTabBarDelegate oldDelegate) =>
      oldDelegate.backgroundColor != backgroundColor;
}
