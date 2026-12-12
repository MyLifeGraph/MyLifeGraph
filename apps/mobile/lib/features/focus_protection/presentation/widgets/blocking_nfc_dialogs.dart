part of '../pages/blocking_page.dart';

class _NfcReplacementDialog extends StatefulWidget {
  const _NfcReplacementDialog({required this.tags});
  final List<Map<String, String>> tags;
  @override
  State<_NfcReplacementDialog> createState() => _NfcReplacementDialogState();
}

class _NfcReplacementDialogState extends State<_NfcReplacementDialog> {
  final _name = TextEditingController(text: 'Backup chip');
  String? _replaceId;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final full = widget.tags.length >= 8;
    final valid =
        _name.text.trim().isNotEmpty &&
        _name.text.trim().length <= 40 &&
        (!full || _replaceId != null);
    return AlertDialog(
      scrollable: true,
      title: const Text('Add replacement chip'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _name,
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: 'Name',
              counterText: '',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.md),
          if (full) ...[
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Replace lost chip'),
              isExpanded: true,
              items: [
                for (final tag in widget.tags)
                  DropdownMenuItem(
                    value: tag['id'],
                    child: Text(tag['name']!, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _replaceId = value),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            full ? 'Only this chip will be replaced.' : 'Old chips stay valid.',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(shape: const StadiumBorder()),
          onPressed: !valid
              ? null
              : () => Navigator.pop(context, (
                  name: _name.text.trim(),
                  replaceId: _replaceId,
                )),
          child: const Text('Scan'),
        ),
      ],
    );
  }
}

class _NfcChipNameDialog extends StatefulWidget {
  const _NfcChipNameDialog({required this.initialName});
  final String initialName;
  @override
  State<_NfcChipNameDialog> createState() => _NfcChipNameDialogState();
}

class _NfcChipNameDialogState extends State<_NfcChipNameDialog> {
  late final _controller = TextEditingController(text: widget.initialName);
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add chip'),
    content: TextField(
      controller: _controller,
      maxLength: 40,
      autofocus: true,
      decoration: const InputDecoration(labelText: 'Name'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: () {
          if (_controller.text.trim().isNotEmpty) {
            Navigator.pop(context, _controller.text.trim());
          }
        },
        child: const Text('Scan'),
      ),
    ],
  );
}
