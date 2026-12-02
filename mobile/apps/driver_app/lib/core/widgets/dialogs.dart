import 'package:flutter/material.dart';

import '../domain/models.dart';

Future<String?> askText(
  BuildContext context,
  String title, {
  String hint = 'Nhập nội dung cụ thể',
  bool numeric = false,
  String? Function(String value)? validate,
}) async {
  final controller = TextEditingController();
  String? error;
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(title, style: const TextStyle(fontSize: 17)),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: numeric
              ? TextInputType.number
              : TextInputType.multiline,
          maxLines: numeric ? 1 : 3,
          decoration: InputDecoration(hintText: hint, errorText: error),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Quay lại'),
          ),
          TextButton(
            onPressed: () {
              final value = controller.text.trim();
              final problem = validate?.call(value);
              if (problem != null) {
                setState(() => error = problem);
              } else if (value.isNotEmpty) {
                Navigator.pop(ctx, value);
              }
            },
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    ),
  );
  // The dialog route can keep the text field alive during its closing animation.
  Future<void>.delayed(const Duration(milliseconds: 300), controller.dispose);
  return result;
}

Future<int?> askCashAmount(
  BuildContext context,
  PaymentSnapshot payment,
) async {
  final input = await askText(
    context,
    'Thực tế đã thu (VND)',
    hint: 'Tối đa ${payment.remaining} đồng',
    numeric: true,
    validate: (value) {
      final amount = int.tryParse(value, radix: 10);
      return amount == null || amount < 0 || amount > payment.remaining
          ? 'Nhập số tiền từ 0 đến ${payment.remaining} đồng.'
          : null;
    },
  );
  return input == null ? null : int.parse(input, radix: 10);
}

Future<bool?> confirmRemoval(BuildContext context, String title) =>
    showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xác nhận xóa'),
          ),
        ],
      ),
    );
