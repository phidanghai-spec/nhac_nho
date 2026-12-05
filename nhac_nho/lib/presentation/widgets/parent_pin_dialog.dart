// Hộp thoại Khóa Phụ Huynh (PIN 4 số) bảo vệ chỉnh sửa lịch hoặc xác nhận uống thuốc ở chế độ Trẻ em.

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

class ParentPinDialog {
  const ParentPinDialog._();

  /// Xác thực mã PIN 4 số của phụ huynh. Trả về `true` nếu nhập đúng.
  static Future<bool> verify(
    BuildContext context,
    String expectedPin, {
    String reason = 'Nhập mã PIN phụ huynh (4 chữ số) để tiếp tục.',
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => _PinDialogBody(
        title: 'Khóa Phụ Huynh',
        subtitle: reason,
        confirmLabel: 'Xác nhận',
        expectedPin: expectedPin,
      ),
    );
    return result == true;
  }

  /// Tạo mới mã PIN 4 số của phụ huynh. Trả về chuỗi 4 chữ số hoặc `null` nếu hủy.
  static Future<String?> create(BuildContext context) async {
    return showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => const _PinDialogBody(
        title: 'Đặt mã PIN Phụ Huynh',
        subtitle:
            'Mã PIN 4 chữ số giúp ngăn trẻ tự ý xóa lịch hoặc bấm xác nhận uống thuốc.',
        confirmLabel: 'Lưu mã PIN',
        expectedPin: null,
      ),
    );
  }
}

class _PinDialogBody extends StatefulWidget {
  const _PinDialogBody({
    required this.title,
    required this.subtitle,
    required this.confirmLabel,
    required this.expectedPin,
  });

  final String title;
  final String subtitle;
  final String confirmLabel;
  final String? expectedPin;

  @override
  State<_PinDialogBody> createState() => _PinDialogBodyState();
}

class _PinDialogBodyState extends State<_PinDialogBody> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final entered = _controller.text.trim();
    if (entered.length != 4 || int.tryParse(entered) == null) {
      setState(() => _error = 'Vui lòng nhập đủ 4 chữ số.');
      return;
    }

    if (widget.expectedPin != null) {
      if (entered == widget.expectedPin) {
        Navigator.of(context).pop(true);
      } else {
        setState(() => _error = 'Mã PIN chưa đúng. Vui lòng thử lại.');
      }
      return;
    }

    Navigator.of(context).pop(entered);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      icon: Icon(
        LucideIcons.shieldCheck,
        size: 32,
        color: theme.colorScheme.primary,
      ),
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.subtitle, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                letterSpacing: 12,
                fontWeight: FontWeight.w800,
              ),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                hintText: '••••',
                counterText: '',
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
