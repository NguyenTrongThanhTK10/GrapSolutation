import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:grap_driver/core/core.dart';
import 'package:grap_driver/core/widgets/app_widgets.dart';

import '../driver_controller.dart';
import 'driver_earnings_panel.dart';

class DriverMapHome extends ConsumerStatefulWidget {
  final DriverViewState view;
  final VoidCallback onEarnings;
  final ValueChanged<Place> onChoosePlace;
  final Future<void> Function() onPublish, onRefresh;
  const DriverMapHome({
    super.key,
    required this.view,
    required this.onEarnings,
    required this.onChoosePlace,
    required this.onPublish,
    required this.onRefresh,
  });
  @override
  ConsumerState<DriverMapHome> createState() => _DriverMapHomeState();
}

class _DriverMapHomeState extends ConsumerState<DriverMapHome> {
  Place? devicePosition;
  DateTime? deviceRecordedAt;
  bool locating = false;
  int cameraRevision = 0;

  Future<void> _locate() async {
    if (locating) return;
    setState(() => locating = true);
    try {
      final position = await ref.read(locationProvider).current();
      if (mounted) {
        setState(() {
          devicePosition = Place(
            id: 'device',
            address: 'Vị trí của bạn',
            latitude: position.latitude,
            longitude: position.longitude,
          );
          deviceRecordedAt = position.recordedAt;
          cameraRevision++;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  void _demoPlaces() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .6,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            const Text(
              'Vị trí thử nghiệm',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const GrapNotice(
              'Chỉ dùng trong chế độ phát triển. Đây không phải vị trí GPS thực tế.',
            ),
            for (final place in widget.view.places)
              ListTile(
                title: Text(place.address),
                leading: const Icon(Icons.place_outlined),
                trailing: widget.view.developmentPlace?.id == place.id
                    ? const Icon(Icons.check_circle, color: grapGreen)
                    : null,
                onTap: () {
                  widget.onChoosePlace(place);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    ),
  );

  Widget _gps(DriverViewState view) => ExpiryBuilder(
    deadline:
        view.position?.recordedAt.add(const Duration(seconds: 30)) ??
        DateTime.fromMillisecondsSinceEpoch(0),
    builder: (seconds) {
      final error = view.locationError;
      final warning = seconds == 0 || error != null;
      final color = warning ? grapWarning : grapGreen;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: warning
                  ? const Color(0xfffff4df)
                  : const Color(0xffedf6ef),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  warning
                      ? Icons.gps_not_fixed_rounded
                      : Icons.gps_fixed_rounded,
                  size: 17,
                  color: color,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    view.demo
                        ? 'Vị trí thử nghiệm'
                        : warning
                        ? 'Cần cập nhật vị trí'
                        : 'Vị trí đã cập nhật',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(error, style: const TextStyle(color: grapWarning)),
          ],
          if (warning && !view.demo)
            TextButton.icon(
              onPressed: view.busy ? null : widget.onPublish,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Cập nhật vị trí'),
            ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final online = view.availability?.online == true;
    final approved = view.availability?.reviewStatus == 'APPROVED';
    final position = view.position;
    final ownPosition = view.demo
        ? view.developmentPlace
        : position == null ||
              (deviceRecordedAt?.isAfter(position.recordedAt) ?? false)
        ? devicePosition
        : Place(
            id: 'driver-position',
            address: 'Vị trí của bạn',
            latitude: position.latitude,
            longitude: position.longitude,
          );
    final (status, description, icon) = switch (view.availability) {
      null => (
        'Chưa tải được trạng thái',
        'Tải lại để kiểm tra khả năng nhận chuyến.',
        Icons.sync_problem_rounded,
      ),
      _ when !approved => (
        'Hồ sơ chưa được duyệt',
        'Kiểm tra hồ sơ để bắt đầu nhận chuyến.',
        Icons.badge_outlined,
      ),
      _ when online => (
        'Đang nhận chuyến',
        'Giữ ứng dụng mở để cập nhật vị trí và nhận lời mời.',
        Icons.sensors_rounded,
      ),
      _ => (
        'Bạn đang ngoại tuyến',
        'Bật nhận chuyến khi bạn sẵn sàng.',
        Icons.power_settings_new_rounded,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        GrapCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GrapIconBadge(icon),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          status,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: grapInk,
                          ),
                        ),
                        Text(
                          description,
                          style: const TextStyle(color: grapMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (online) ...[const SizedBox(height: 12), _gps(view)],
              if (view.demo)
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: view.busy ? null : _demoPlaces,
                      child: const Text('Chọn vị trí thử nghiệm'),
                    ),
                    TextButton(
                      onPressed: view.busy || !online ? null : widget.onPublish,
                      child: const Text('Gửi vị trí thử'),
                    ),
                  ],
                ),
            ],
          ),
        ),
        Stack(
          children: [
            GrapMap(
              cameraRevision: cameraRevision,
              pickup: view.offer?.pickup,
              driver: ownPosition,
              height: (MediaQuery.sizeOf(context).height * .38).clamp(
                200.0,
                340.0,
              ),
              showControls: false,
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Column(
                spacing: 8,
                children: [
                  IconButton.filled(
                    tooltip: view.demo
                        ? 'Về vị trí thử nghiệm'
                        : 'Vị trí của tôi',
                    onPressed: view.demo
                        ? ownPosition == null
                              ? null
                              : () => setState(() => cameraRevision++)
                        : locating
                        ? null
                        : _locate,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: grapInk,
                    ),
                    icon: locating
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location_rounded),
                  ),
                  IconButton.filled(
                    tooltip: 'Làm mới trạng thái',
                    onPressed: view.busy ? null : widget.onRefresh,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: grapInk,
                    ),
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
        DriverEarningsHero(
          earnings: view.earnings,
          onTap: widget.onEarnings,
          compact: true,
        ),
      ],
    );
  }
}
