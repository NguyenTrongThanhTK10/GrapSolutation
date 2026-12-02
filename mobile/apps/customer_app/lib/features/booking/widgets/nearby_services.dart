import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:grap_customer/core/core.dart';
import 'package:grap_customer/core/widgets/app_widgets.dart';

class NearbyServicesPanel extends ConsumerWidget {
  final Place pickup;
  final Place? dropoff;
  final String? service;

  const NearbyServicesPanel({
    super.key,
    required this.pickup,
    this.dropoff,
    this.service,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = nearbyServicesProvider(pickup);
    final state = ref.watch(provider);
    final data = state.hasError ? null : state.asData?.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              dropoff == null ? 'Xe gần điểm đón' : 'Bản đồ hành trình',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            IconButton(
              tooltip: 'Cập nhật xe gần đây',
              onPressed: state.isLoading
                  ? null
                  : () => ref.invalidate(provider),
              icon: const Icon(Icons.refresh, size: 20),
            ),
          ],
        ),
        state.when(
          skipLoadingOnRefresh: false,
          loading: () => const LinearProgressIndicator(
            semanticsLabel: 'Đang kiểm tra xe gần điểm đón',
          ),
          error: (_, _) => const Text(
            'Chưa kiểm tra được xe gần đây. Đang kết nối lại. Bạn vẫn có thể xem giá và đặt xe.',
            style: TextStyle(fontSize: 13, color: grapMuted),
          ),
          data: (data) => ExpiryBuilder(
            deadline: data.freshUntil,
            builder: (seconds) {
              if (seconds == 0) {
                return const Text(
                  'Thông tin xe đã cũ. Đang cập nhật lại vị trí tài xế.',
                  style: TextStyle(fontSize: 13, color: grapMuted),
                );
              }
              if (!data.inServiceZone) {
                return const Text(
                  'Điểm đón hiện nằm ngoài vùng phục vụ. Hãy chọn điểm khác.',
                  style: TextStyle(color: grapWarning),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${service == null ? data.counts.values.fold<int>(0, (sum, value) => sum + value) : data.counts[service] ?? 0} xe${service == null ? '' : ' ${serviceLabel(service!)}'} trong ${(data.radiusMeters / 1000).toStringAsFixed(0)} km',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: grapGreen,
                    ),
                  ),
                  if (service != null)
                    const Text(
                      'Vị trí xe hiển thị gần đúng.',
                      style: TextStyle(fontSize: 13, color: grapMuted),
                    ),
                ],
              );
            },
          ),
        ),
        if (service != null) ...[
          const SizedBox(height: 10),
          ExpiryBuilder(
            deadline:
                data?.freshUntil ?? DateTime.fromMillisecondsSinceEpoch(0),
            builder: (seconds) => GrapMap(
              pickup: pickup,
              dropoff: dropoff,
              height: 240,
              nearbyDrivers: seconds == 0 || data?.inServiceZone != true
                  ? const []
                  : data!.drivers
                        .where(
                          (driver) =>
                              driver.service == service &&
                              driver.freshUntil.isAfter(DateTime.now()),
                        )
                        .toList(),
            ),
          ),
          if (dropoff != null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Đường nối hai điểm chỉ mang tính minh họa.',
                style: TextStyle(fontSize: 13, color: grapMuted),
              ),
            ),
        ],
      ],
    );
  }
}
