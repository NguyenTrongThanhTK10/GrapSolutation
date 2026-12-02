import 'package:flutter/material.dart';
import 'package:grap_customer/core/domain/booking_discovery.dart';
import 'package:grap_customer/core/domain/models.dart';
import 'package:grap_customer/core/widgets/app_widgets.dart';

class RideServicePicker extends StatelessWidget {
  final String selected;
  final bool enabled;
  final Map<String, QuoteSnapshot> quotes;
  final Map<String, String> errors;
  final bool loading;
  final NearbyAvailability? availability;
  final ValueChanged<String> onSelected;

  const RideServicePicker({
    super.key,
    required this.selected,
    required this.enabled,
    required this.onSelected,
    this.quotes = const {},
    this.errors = const {},
    this.loading = false,
    this.availability,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      for (final (code, asset, label, seats) in const [
        ('BIKE', 'bike', 'Xe máy', '1 hành khách'),
        ('CAR_4', 'car', 'Ô tô 4 chỗ', 'Tối đa 4 khách'),
        ('CAR_7', 'suv', 'Ô tô 7 chỗ', 'Tối đa 7 khách'),
      ])
        Semantics(
          button: true,
          selected: selected == code,
          enabled: enabled,
          child: Material(
            color: selected == code ? const Color(0xffedf7f0) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: selected == code ? grapGreen : const Color(0xffe2ebe5),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? () => onSelected(code) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/illustrations/ride_$asset.png',
                      width: 60,
                      height: 54,
                      fit: BoxFit.contain,
                      cacheWidth: 192,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 3,
                        children: [
                          Text(
                            label,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 3,
                            children: [
                              Text(
                                seats,
                                style: const TextStyle(
                                  color: grapMuted,
                                  fontSize: 13,
                                ),
                              ),
                              _availability(code),
                            ],
                          ),
                          _price(code),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      selected == code
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 21,
                      color: selected == code ? grapGreen : grapMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );

  Widget _price(String code) {
    final quote = quotes[code];
    if (quote == null) {
      if (errors.containsKey(code)) {
        return const Text(
          'Chưa có giá',
          style: TextStyle(fontSize: 13, color: grapWarning),
        );
      }
      return loading
          ? const Text(
              'Đang lấy giá…',
              style: TextStyle(fontSize: 13, color: grapMuted),
            )
          : const SizedBox.shrink();
    }
    return ExpiryBuilder(
      deadline: quote.expiresAt,
      builder: (seconds) => Wrap(
        spacing: 8,
        runSpacing: 3,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            seconds == 0 ? 'Giá hết hạn' : vnd(quote.fare.payable),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: seconds == 0 ? grapWarning : grapGreen,
            ),
          ),
          if (seconds > 0)
            Text(
              '${(quote.distanceMeters / 1000).toStringAsFixed(1)} km · '
              '${(quote.durationSeconds / 60).ceil()} phút di chuyển',
              style: const TextStyle(fontSize: 13, color: grapMuted),
            ),
        ],
      ),
    );
  }

  Widget _availability(String code) {
    final data = availability;
    if (data == null || !data.inServiceZone) return const SizedBox.shrink();
    return ExpiryBuilder(
      deadline: data.freshUntil,
      builder: (seconds) => seconds == 0
          ? const SizedBox.shrink()
          : Text(
              '${data.counts[code] ?? 0} xe gần điểm đón',
              style: const TextStyle(fontSize: 13, color: grapMuted),
            ),
    );
  }
}
