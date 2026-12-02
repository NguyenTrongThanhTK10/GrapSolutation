import 'package:flutter/material.dart';
import 'package:grap_customer/core/domain/models.dart';
import 'package:grap_customer/core/widgets/app_widgets.dart';

class BookingActionBar extends StatelessWidget {
  final QuoteSnapshot? quote;
  final String? service;
  final bool busy, hasRoute;
  final bool loadingQuotes;
  final VoidCallback? onChooseRoute;
  final VoidCallback onQuote, onBook;

  const BookingActionBar({
    super.key,
    this.quote,
    this.service,
    this.loadingQuotes = false,
    this.onChooseRoute,
    required this.busy,
    required this.hasRoute,
    required this.onQuote,
    required this.onBook,
  });

  @override
  Widget build(BuildContext context) {
    final currentQuote = quote;
    if (currentQuote == null) {
      return GrapActionSurface(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: busy || loadingQuotes
                ? null
                : hasRoute
                ? onQuote
                : onChooseRoute,
            child: Text(
              loadingQuotes
                  ? 'Đang so sánh giá…'
                  : busy
                  ? 'Đang xử lý…'
                  : !hasRoute && onChooseRoute != null
                  ? 'Chọn hành trình'
                  : 'Xem giá chuyến đi',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return ExpiryBuilder(
      deadline: currentQuote.expiresAt,
      builder: (seconds) => _layout(
        context,
        summary: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 4,
              children: [
                Text(
                  vnd(currentQuote.fare.payable),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: grapInk,
                  ),
                ),
                if (service != null || MediaQuery.sizeOf(context).height >= 500)
                  Text(
                    service == null
                        ? 'Thanh toán tiền mặt'
                        : '${serviceLabel(service!)} · Tiền mặt',
                    style: const TextStyle(color: grapMuted, fontSize: 14),
                  ),
              ],
            ),
            Text(
              seconds > 0
                  ? 'Giữ giá trong $seconds giây'
                  : 'Giá đã hết hạn. Vui lòng xem giá mới.',
              style: TextStyle(
                color: seconds > 0 ? grapMuted : grapWarning,
                fontSize: 14,
              ),
            ),
          ],
        ),
        action: FilledButton(
          onPressed: busy || (loadingQuotes && seconds == 0)
              ? null
              : seconds == 0
              ? onQuote
              : onBook,
          child: Text(
            busy
                ? 'Đang xác nhận…'
                : seconds == 0
                ? 'Lấy báo giá mới'
                : 'Xác nhận đặt xe',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _layout(
    BuildContext context, {
    required Widget summary,
    required Widget action,
  }) => GrapActionSurface(
    child: LayoutBuilder(
      builder: (context, constraints) => MediaQuery.sizeOf(context).height < 500
          ? Row(
              children: [
                Expanded(child: summary),
                const SizedBox(width: 16),
                SizedBox(width: constraints.maxWidth * .42, child: action),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [summary, const SizedBox(height: 10), action],
            ),
    ),
  );
}
