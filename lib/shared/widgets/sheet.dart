import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:kolo/core/money/money.dart';
import 'package:kolo/shared/design_system/theme.dart';
import 'package:kolo/shared/widgets/art.dart';

/// Presents a sheet over the tab bar, the iOS way.
Future<T?> presentSheet<T>(
  BuildContext context,
  Widget Function(ScrollController controller) builder,
) => showCupertinoSheet<T>(
  context: context,
  scrollableBuilder: (_, controller) => builder(controller),
);

/// A sheet with Cancel on the leading side and the action on the trailing
/// side, disabled until the form is valid.
class SheetScaffold extends StatelessWidget {
  const SheetScaffold({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.controller,
    required this.children,
    this.onCancel,
    this.busy = false,
  });

  final String title;
  final String actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onCancel;
  final ScrollController controller;
  final List<Widget> children;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: KoloColors.background,
      navigationBar: CupertinoNavigationBar(
        automaticallyImplyLeading: false,
        backgroundColor: KoloColors.background,
        border: null,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: onCancel ?? () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        middle: Text(title),
        trailing: busy
            ? const CupertinoActivityIndicator()
            : CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: onAction,
                child: Text(
                  actionLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
      ),
      child: SafeArea(
        child: ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(
            context.pageInset,
            KoloSpace.l,
            context.pageInset,
            KoloSpace.xxl,
          ),
          children: children,
        ),
      ),
    );
  }
}

/// Asks before throwing away edits.
Future<bool> confirmDiscard(BuildContext context) async {
  final discard = await showCupertinoModalPopup<bool>(
    context: context,
    builder: (context) => CupertinoActionSheet(
      actions: [
        CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Discard Changes'),
        ),
      ],
      cancelButton: CupertinoActionSheetAction(
        isDefaultAction: true,
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Keep Editing'),
      ),
    ),
  );
  return discard ?? false;
}

/// Groups whole naira with commas as people type, and caps the length.
class NairaInputFormatter extends TextInputFormatter {
  static const maxDigits = 10; // ₦9,999,999,999

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.length > maxDigits) return oldValue;
    final text = Money.groupDigits(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// The large amount entry at the top of money sheets.
class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    this.autofocus = true,
    this.label = 'Amount in naira',
    this.color,
    this.onChanged,
  });

  final TextEditingController controller;
  final bool autofocus;
  final String label;
  final Color? color;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final style = KoloType.hero.copyWith(
      color: context.resolve(color ?? KoloColors.label),
    );
    return Semantics(
      label: label,
      textField: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ExcludeSemantics(child: Text('₦', style: style)),
          Flexible(
            child: IntrinsicWidth(
              child: CupertinoTextField.borderless(
                controller: controller,
                autofocus: autofocus,
                placeholder: '0',
                placeholderStyle: style.copyWith(
                  color: context.resolve(CupertinoColors.placeholderText),
                ),
                style: style,
                keyboardType: TextInputType.number,
                inputFormatters: [NairaInputFormatter()],
                autocorrect: false,
                enableSuggestions: false,
                textAlign: TextAlign.start,
                padding: const EdgeInsets.symmetric(vertical: 4),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A selectable choice with an icon. Selection shows a check mark and border,
/// not just colour.
class ChoiceChip extends StatelessWidget {
  const ChoiceChip({
    super.key,
    required this.label,
    required this.art,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;

  /// 3D icon key from assets/art.
  final String art;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = context.resolve(color);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? tint.withValues(alpha: 0.16)
                : context.resolve(KoloColors.surface),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? tint : context.resolve(KoloColors.separator),
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              selected
                  ? Icon(CupertinoIcons.checkmark_alt, size: 18, color: tint)
                  : Art(art, size: 22),
              const SizedBox(width: 6),
              Flexible(child: Text(label, style: KoloType.subheadline)),
            ],
          ),
        ),
      ),
    );
  }
}
