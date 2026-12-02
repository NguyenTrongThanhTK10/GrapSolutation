import 'dart:async';

import 'package:grap_customer/features/chat/presentation/ride_chat_screen.dart';

import 'package:grap_customer/core/push/push_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:grap_customer/core/core.dart';
import 'package:grap_customer/core/widgets/app_widgets.dart';
import 'package:grap_customer/features/account/presentation/account_screens.dart';
import 'package:grap_customer/features/journey/presentation/journey_screens.dart';
import 'package:grap_customer/features/journey/presentation/ride_journey_map.dart';
import 'package:grap_customer/features/privacy/presentation/privacy_screens.dart';

import '../statistics/statistics_screen.dart';
import '../places/presentation/place_picker_screen.dart';
import 'customer_controller.dart';
import 'widgets/booking_action_bar.dart';
import 'widgets/booking_place_sheet.dart';
import 'widgets/ride_service_picker.dart';
import 'widgets/nearby_services.dart';
import 'widgets/place_search.dart';

class CustomerScreen extends ConsumerStatefulWidget {
  final GrapUser user;
  const CustomerScreen({super.key, required this.user});
  @override
  ConsumerState<CustomerScreen> createState() => _CustomerScreenState();
}

class _CustomerScreenState extends ConsumerState<CustomerScreen>
    with WidgetsBindingObserver {
  int tab = 0;
  final _vehicleHeading = GlobalKey();
  CustomerController get controller =>
      ref.read(customerControllerProvider.notifier);
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    controller.setForeground(state == AppLifecycleState.resumed);
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(customerControllerProvider);
    final booking = snapshot.asData?.value;

    ref.listen(customerControllerProvider, (previous, next) {
      if (tab == 0 &&
          previous?.value?.quoteOptions.isNotEmpty != true &&
          next.value?.quoteOptions.isNotEmpty == true) {
        unawaited(_scrollToVehicleOptions());
      }
    });
    ref.listen(pushIntentProvider, (previous, next) {
      if (next == null ||
          ref.read(sessionProvider).value?.id != next.message.userId) {
        return;
      }
      if (next.opened && const ['ride', 'offer'].contains(next.message.kind)) {
        setState(() => tab = 0);
      }
      if (snapshot.hasError) {
        ref.invalidate(customerControllerProvider);
      } else {
        unawaited(controller.refresh());
      }
    });
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 66,
        backgroundColor: const Color(0xfff7f9f8),
        title: const GrapBrandLockup(),
        actions: [
          IconButton(
            tooltip: 'Thông báo',
            icon: const Icon(Icons.notifications_none_rounded, color: grapInk),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const NotificationsScreen(),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Hỗ trợ',
            icon: const Icon(Icons.headset_mic_outlined, color: grapInk),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const SupportInboxScreen(),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Liên hệ tin cậy',
            icon: const Icon(Icons.health_and_safety_outlined, color: grapInk),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const SafetyContactsScreen(),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tab == 0 && booking != null && booking.ride == null)
            BookingActionBar(
              quote: booking.quote,
              service: booking.service,
              busy: booking.busy,
              hasRoute:
                  booking.pickup != null &&
                  booking.dropoff != null &&
                  placeKey(booking.pickup!) != placeKey(booking.dropoff!),
              loadingQuotes: booking.pricing,
              onChooseRoute: () =>
                  _choosePlace(booking, pickup: booking.pickup == null),
              onQuote: controller.quote,
              onBook: controller.book,
            ),
          NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (index) => setState(() => tab = index),
            backgroundColor: Colors.white,
            indicatorColor: const Color(0xffe4f3e9),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded, color: grapGreen),
                label: 'Đặt xe',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                label: 'Hành trình',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                label: 'Tài khoản',
              ),
            ],
          ),
        ],
      ),
      body: snapshot.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(25),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GrapNotice(error.toString(), error: true),
                FilledButton(
                  onPressed: () => ref.invalidate(customerControllerProvider),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ),
        data: (s) => RefreshIndicator(
          onRefresh: controller.refresh,
          child: ListView(
            key: PageStorageKey((tab, tab == 0 ? s.ride?.id : null)),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
            children: [
              GrapRecoveryBanner(onRecovered: controller.refresh),
              if (s.error != null) GrapNotice(s.error!, error: true),
              if (s.message != null) GrapNotice(s.message!),
              if (tab == 0) ...(s.ride == null ? _booking(s) : _activeRide(s)),
              if (tab == 1) ...[
                OutlinedButton.icon(
                  icon: const Icon(Icons.bar_chart_rounded),
                  label: const Text('Thống kê chuyến & chi tiêu'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const RideStatisticsScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GrapHistoryPanel(
                  onRebook: (ride) {
                    controller.rebook(ride);
                    setState(() => tab = 0);
                  },
                ),
              ],
              if (tab == 2) ...[
                const Text(
                  'Không gian của bạn',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                    color: grapInk,
                  ),
                ),
                const SizedBox(height: 22),
                const GrapAccountPanel(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _scrollToVehicleOptions() async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted ||
        tab != 0 ||
        ref.read(customerControllerProvider).value?.quoteOptions.isNotEmpty !=
            true) {
      return;
    }
    final heading = _vehicleHeading.currentContext;
    if (heading != null && heading.mounted) {
      await Scrollable.ensureVisible(
        heading,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _choosePlace(CustomerState s, {required bool pickup}) async {
    final actor = ref.read(sessionProvider).value?.id;
    final place = await showModalBottomSheet<Place>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => BookingPlaceSheet(
        title: pickup ? 'Chọn điểm đón' : 'Bạn muốn đến đâu?',
        selected: pickup ? s.pickup : s.dropoff,
        places: s.places,
        recent: s.history
            .map((ride) => pickup ? ride.pickup : ride.dropoff)
            .toList(),
        demo: s.demo,
      ),
    );
    if (!mounted ||
        place == null ||
        actor != ref.read(sessionProvider).value?.id) {
      return;
    }
    if (pickup) {
      controller.selectPickup(place);
    } else {
      controller.selectDropoff(place);
    }
  }

  Widget _placeField(CustomerState s, {required bool pickup}) {
    final place = pickup ? s.pickup : s.dropoff;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: GrapIconBadge(
        pickup ? Icons.my_location_rounded : Icons.location_on_rounded,
        size: 36,
      ),
      title: Text(
        pickup ? 'Điểm đón' : 'Điểm đến',
        style: const TextStyle(fontSize: 14, color: grapMuted),
      ),
      subtitle: Text(
        place?.address ?? (pickup ? 'Chọn điểm đón' : 'Bạn muốn đến đâu?'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: grapInk,
        ),
      ),
      trailing: const Icon(Icons.chevron_right, color: grapMuted),
      onTap: s.busy ? null : () => _choosePlace(s, pickup: pickup),
    );
  }

  Future<void> _chooseSavedDestination() async {
    final actor = ref.read(sessionProvider).value?.id;
    final place = await Navigator.push<Place>(
      context,
      MaterialPageRoute(builder: (_) => const SavedPlacesScreen(select: true)),
    );
    if (mounted &&
        place != null &&
        actor == ref.read(sessionProvider).value?.id) {
      controller.selectDropoff(place);
    }
  }

  Future<void> _gpsPickup() async {
    final actor = ref.read(sessionProvider).value?.id;
    final point = await Navigator.push<Place>(
      context,
      MaterialPageRoute(
        builder: (_) => const PlacePickerScreen(
          title: 'Xác nhận điểm đón',
          locateOnOpen: true,
        ),
      ),
    );
    if (mounted &&
        point != null &&
        actor == ref.read(sessionProvider).value?.id) {
      controller.selectPickup(point);
    }
  }

  List<Widget> _booking(CustomerState s) {
    final pickup = s.pickup;
    final dropoff = s.dropoff;
    final availability = pickup == null
        ? null
        : ref.watch(nearbyServicesProvider(pickup)).asData?.value;
    final recent = dropoff == null
        ? uniquePlaces(s.history.map((r) => r.dropoff))
              .where((p) => pickup == null || placeKey(p) != placeKey(pickup))
              .take(4)
              .toList()
        : const <Place>[];
    final quotes = s.quoteOptions;

    return [
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xff123f31), Color(0xff086447)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Đi đâu hôm nay?',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -.6,
                            ),
                          ),
                        ),
                        if (pickup != null &&
                            dropoff != null &&
                            placeKey(pickup) != placeKey(dropoff))
                          IconButton(
                            tooltip: 'Đảo điểm đón và điểm đến',
                            style: IconButton.styleFrom(
                              foregroundColor: Colors.white,
                              disabledForegroundColor: Colors.white38,
                              backgroundColor: Colors.white12,
                            ),
                            icon: const Icon(Icons.swap_vert_rounded),
                            onPressed: s.busy ? null : controller.swapPlaces,
                          ),
                      ],
                    ),
                  ),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        _placeField(s, pickup: true),
                        const Divider(height: 1, indent: 64, endIndent: 16),
                        _placeField(s, pickup: false),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                icon: const Icon(Icons.my_location_rounded, size: 18),
                label: const Text('Vị trí của tôi'),
                onPressed: s.busy ? null : _gpsPickup,
              ),
              TextButton.icon(
                icon: const Icon(Icons.bookmark_border_rounded, size: 18),
                label: const Text('Địa chỉ đã lưu'),
                onPressed: s.busy ? null : _chooseSavedDestination,
              ),
            ],
          ),
          if (recent.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Điểm đến gần đây',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in recent)
                  ActionChip(
                    avatar: const Icon(Icons.history_rounded, size: 18),
                    label: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 210),
                      child: Text(
                        p.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    tooltip: p.address,
                    onPressed: s.busy
                        ? null
                        : () => controller.selectDropoff(p),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          Text(
            'Chọn loại xe',
            key: _vehicleHeading,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: grapInk,
            ),
          ),
          if (s.demo)
            const GrapNotice(
              'Đang dùng địa điểm và tuyến mẫu. Giá, quãng đường và thời gian là dữ liệu thử nghiệm.',
            ),
          const SizedBox(height: 12),
          RideServicePicker(
            selected: s.service,
            enabled: !s.busy,
            onSelected: controller.selectService,
            quotes: quotes,
            errors: s.quoteErrors,
            loading: s.pricing,
            availability: availability,
          ),
          if (!s.pricing && quotes.length > 1)
            Align(
              alignment: Alignment.centerRight,
              child: ExpiryBuilder(
                deadline: quotes.values
                    .map((quote) => quote.expiresAt)
                    .reduce((a, b) => a.isAfter(b) ? a : b),
                builder: (seconds) => TextButton.icon(
                  onPressed: s.busy || seconds == 0
                      ? null
                      : () {
                          final choices =
                              quotes.entries
                                  .where((entry) => !entry.value.expired)
                                  .toList()
                                ..sort(
                                  (a, b) => a.value.fare.payable.compareTo(
                                    b.value.fare.payable,
                                  ),
                                );
                          if (choices.isNotEmpty) {
                            controller.selectService(choices.first.key);
                          }
                        },
                  icon: const Icon(Icons.savings_outlined, size: 18),
                  label: const Text('Chọn giá thấp nhất'),
                ),
              ),
            ),
          if (pickup != null) ...[
            const SizedBox(height: 20),
            GrapCard(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
              child: NearbyServicesPanel(
                pickup: pickup,
                dropoff: dropoff,
                service: s.service,
              ),
            ),
          ],
        ],
      ),
    ];
  }

  List<Widget> _activeRide(CustomerState s) {
    final ride = s.ride!;
    return [
      Text(
        '${ride.code} · ${serviceLabel(ride.service)}',
        style: const TextStyle(fontSize: 14, color: grapMuted),
      ),
      const SizedBox(height: 6),
      Text(
        stateLabel(ride.status),
        style: const TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.w700,
          color: grapInk,
        ),
      ),
      const SizedBox(height: 20),
      RideJourneyMap(ride: ride),
      const SizedBox(height: 18),
      GrapCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RouteSummary(ride),
            const Divider(),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                const Text(
                  'Cước chuyến · Tiền mặt',
                  style: TextStyle(color: grapMuted, fontSize: 14),
                ),
                Text(
                  vnd(ride.fare.payable),
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    color: grapGreen,
                  ),
                ),
              ],
            ),
            if (ride.pickupPin != null) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xfff0f8f2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    const Text(
                      'MÃ XÁC NHẬN ĐÓN KHÁCH',
                      style: TextStyle(
                        fontSize: 14,
                        letterSpacing: 1,
                        color: grapMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      ride.pickupPin!,
                      style: const TextStyle(
                        fontSize: 37,
                        letterSpacing: 15,
                        fontWeight: FontWeight.w700,
                        color: grapGreen,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Chỉ cung cấp sau khi đã gặp đúng tài xế.',
                      style: TextStyle(fontSize: 14, color: grapMuted),
                    ),
                  ],
                ),
              ),
            ],
            if (ride.driver != null) ...[
              const Divider(),
              RideChatButton(rideId: ride.id, readOnly: !ride.active),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0xffe9f4ed),
                  child: Icon(Icons.person_outline, color: grapGreen),
                ),
                title: Text(
                  ride.driver!.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${ride.driver!.vehicle} · ${ride.driver!.color}\n${ride.driver!.plate}',
                  style: const TextStyle(fontSize: 14, height: 1.7),
                ),
              ),
              if (ride.driver!.locationAt == null ||
                  DateTime.now()
                          .difference(ride.driver!.locationAt!)
                          .inSeconds >
                      30)
                const GrapNotice(
                  'Vị trí tài xế đang gián đoạn hoặc chưa được cập nhật. Chuyến vẫn tiếp tục.',
                ),
            ],
            if (ride.payment != null) ...[
              const Divider(),
              GrapStatus(ride.payment!.status),
              const SizedBox(height: 8),
              Text(
                'Còn phải thanh toán: ${vnd(ride.payment!.remaining)}',
                style: const TextStyle(fontSize: 14, color: grapMuted),
              ),
            ],
            const SizedBox(height: 20),
            if ([
              'SEARCHING',
              'ASSIGNED',
              'DRIVER_ARRIVED',
            ].contains(ride.status))
              OutlinedButton(
                onPressed: s.busy
                    ? null
                    : () async {
                        final reason = await askText(
                          context,
                          'Lý do hủy chuyến',
                        );
                        if (mounted && reason != null) {
                          await controller.cancel(reason, rideId: ride.id);
                        }
                      },
                child: const Text('Hủy chuyến · Miễn phí'),
              ),
            if (ride.active) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: s.busy
                          ? null
                          : () async {
                              await showDialog<void>(
                                context: context,
                                builder: (_) => RideShareSheet(ride: ride),
                              );
                            },
                      icon: const Icon(Icons.share_outlined, size: 18),
                      label: const Text(
                        'Chia sẻ',
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: s.busy
                          ? null
                          : () async {
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Gửi cảnh báo an toàn?'),
                                  content: const Text(
                                    'Gửi cho đội hỗ trợ nội bộ khi có mạng. Chưa cam kết lực lượng khẩn cấp đã tiếp nhận.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      child: const Text('Quay lại'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('Gửi cảnh báo'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmed == true) await controller.sos();
                            },
                      icon: const Icon(
                        Icons.shield_outlined,
                        size: 18,
                        color: Color(0xffc88b72),
                      ),
                      label: const Text(
                        'SOS',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xffc88b72),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (!ride.active) ...[
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => RideReceiptScreen(rideId: ride.id),
                  ),
                ),
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Chi tiết cước và đánh giá'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: controller.newBooking,
                child: const Text('Đặt hành trình mới'),
              ),
            ],
          ],
        ),
      ),
    ];
  }
}
