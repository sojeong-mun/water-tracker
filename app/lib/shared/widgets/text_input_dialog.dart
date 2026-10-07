import 'package:flutter/material.dart';

/// 확인을 누르면 trim하지 않은 원문을 돌려준다. validator가 문구를 돌려주면 닫지 않는다.
Future<String?> showTextInputDialog(
  BuildContext context, {
  required String title,
  required String initial,
  String? suffix,
  TextInputType keyboardType = TextInputType.text,
  int? maxLength,
  required String? Function(String value) validator,
}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _TextInputDialog(
        title: title,
        initial: initial,
        suffix: suffix,
        keyboardType: keyboardType,
        maxLength: maxLength,
        validator: validator,
      ),
    );

Future<bool> showConfirmDialog(BuildContext context, {required String title, required String confirmLabel}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(title),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
          TextButton(
            key: const Key('confirm-ok'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ) ??
    false;

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.initial,
    required this.suffix,
    required this.keyboardType,
    required this.maxLength,
    required this.validator,
  });

  final String title;
  final String initial;
  final String? suffix;
  final TextInputType keyboardType;
  final int? maxLength;
  final String? Function(String value) validator;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final error = widget.validator(_controller.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, _controller.text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: TextField(
          key: const Key('dialog-input'),
          controller: _controller,
          autofocus: true,
          keyboardType: widget.keyboardType,
          maxLength: widget.maxLength,
          decoration: InputDecoration(suffixText: widget.suffix, errorText: _error),
          onSubmitted: (_) => _submit(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
          TextButton(key: const Key('dialog-ok'), onPressed: _submit, child: const Text('확인')),
        ],
      );
}
