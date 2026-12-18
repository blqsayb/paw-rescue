import 'package:flutter/material.dart';
import 'package:pawrescue/services.dart';
import 'package:pawrescue/theme.dart';

/// Sunny-yellow pill button with a crisp dark outline and tactile offset shadow.
class PeekPillButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  const PeekPillButton({
    super.key,
    required this.label,
    this.onPressed,
    this.busy = false,
  });

  @override
  State<PeekPillButton> createState() => _PeekPillButtonState();
}

class _PeekPillButtonState extends State<PeekPillButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = !widget.busy && widget.onPressed != null;
    final activePress = _pressed && enabled;
    return AnimatedScale(
      scale: activePress ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink,
              offset: Offset(0, activePress ? 1 : 3),
            ),
          ],
        ),
        child: Material(
          color: activePress ? AppColors.primaryDark : AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: InkWell(
            onTap: enabled ? widget.onPressed : null,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Container(
              height: 54,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: AppColors.ink, width: 1.8),
              ),
              child: widget.busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.ink,
                      ),
                    )
                  : Text(
                      widget.label,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Outlined storybook card with a crisp ink border and retro offset shadow.
class StorybookCard extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry? padding;
  final Clip clipBehavior;

  const StorybookCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding,
    this.clipBehavior = Clip.antiAlias,
  });

  @override
  Widget build(BuildContext context) {
    final content = padding != null
        ? Padding(padding: padding!, child: child)
        : child;
    return Container(
      clipBehavior: clipBehavior,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.ink, width: 1.6),
        boxShadow: const [
          BoxShadow(color: AppColors.ink, offset: Offset(0, 3)),
        ],
      ),
      child: content,
    );
  }
}

/// Circular or rounded-square pastel badge with crisp ink outline.
class StorybookIconBadge extends StatelessWidget {
  final Widget child;
  final Color color;
  final double size;
  final double borderRadius;

  const StorybookIconBadge({
    super.key,
    required this.child,
    this.color = AppColors.primarySoft,
    this.size = 38,
    this.borderRadius = 999,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.ink, width: 1.4),
      ),
      child: child,
    );
  }
}

/// Subtle low-opacity floating pixel paw prints for cream storybook canvases.
class PawWatermarkLayer extends StatelessWidget {
  const PawWatermarkLayer({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            left: -10,
            top: 170,
            child: Opacity(
              opacity: 0.07,
              child: Transform.rotate(
                angle: -0.25,
                child: Image.asset(
                  'assets/animals/other.png',
                  width: 68,
                  height: 68,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
          ),
          Positioned(
            right: -12,
            top: 230,
            child: Opacity(
              opacity: 0.07,
              child: Transform.rotate(
                angle: 0.3,
                child: Image.asset(
                  'assets/animals/other.png',
                  width: 72,
                  height: 72,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
          ),
          Positioned(
            left: 18,
            bottom: 130,
            child: Opacity(
              opacity: 0.06,
              child: Transform.rotate(
                angle: 0.2,
                child: Image.asset(
                  'assets/animals/other.png',
                  width: 56,
                  height: 56,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Balanced side-by-side storybook pill buttons for AlertDialog actions.
class StorybookDialogActions extends StatelessWidget {
  final String cancelLabel;
  final String confirmLabel;
  final VoidCallback? onCancel;
  final VoidCallback? onConfirm;
  final bool destructive;
  final bool busy;

  const StorybookDialogActions({
    super.key,
    this.cancelLabel = 'Cancel',
    required this.confirmLabel,
    this.onCancel,
    this.onConfirm,
    this.destructive = false,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = destructive ? AppColors.rescue : AppColors.primary;
    final fg = destructive ? Colors.white : AppColors.ink;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: busy ? null : onCancel,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.ink,
              minimumSize: const Size(0, 46),
              side: const BorderSide(color: AppColors.ink, width: 1.6),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: Text(
              cancelLabel,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              boxShadow: const [
                BoxShadow(color: AppColors.ink, offset: Offset(0, 2)),
              ],
            ),
            child: FilledButton(
              onPressed: busy ? null : onConfirm,
              style: FilledButton.styleFrom(
                backgroundColor: bg,
                foregroundColor: fg,
                elevation: 0,
                minimumSize: const Size(0, 46),
                shape: const StadiumBorder(
                  side: BorderSide(color: AppColors.ink, width: 1.6),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: busy
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: fg,
                      ),
                    )
                  : Text(
                      confirmLabel,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: fg,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Displays a reporter's full name, resolving from /users/{userId} when
/// needed so older cases also show full names instead of email prefixes.
class ReporterNameText extends StatelessWidget {
  final String userId;
  final String fallback;
  final String prefix;
  final String suffix;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  const ReporterNameText({
    super.key,
    required this.userId,
    required this.fallback,
    this.prefix = '',
    this.suffix = '',
    this.style,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    final cached = FirestoreService.cachedUserName(userId);
    final initial = cached ?? fallback;
    final shouldResolve =
        userId.isNotEmpty && userId != 'demo' && cached == null;

    if (!shouldResolve) {
      return Text(
        '$prefix$initial$suffix',
        style: style,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    return FutureBuilder<String>(
      initialData: initial,
      future: FirestoreService().resolveReporterName(userId, fallback),
      builder: (context, snap) {
        final name = snap.data ?? initial;
        return Text(
          '$prefix$name$suffix',
          style: style,
          maxLines: maxLines,
          overflow: overflow,
        );
      },
    );
  }
}

/// Option descriptor for [StorybookDropdown].
class StorybookDropdownOption<T> {
  const StorybookDropdownOption({
    required this.value,
    required this.label,
    this.leading,
  });

  final T value;
  final String label;
  final Widget? leading;
}

/// Tactile Paw Rescue styled dropdown pill and cream/yellow outlined popup menu.
class StorybookDropdown<T> extends StatelessWidget {
  const StorybookDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.allowReset = true,
    this.resetLabel,
    this.highlightSelected = true,
    this.expand = false,
    this.leadingWhenEmpty,
    this.hasError = false,
  });

  final String label;
  final T? value;
  final List<StorybookDropdownOption<T>> options;
  final ValueChanged<T?> onChanged;
  final bool allowReset;
  final String? resetLabel;
  final bool highlightSelected;
  final bool expand;
  final Widget? leadingWhenEmpty;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    StorybookDropdownOption<T>? selected;
    for (final opt in options) {
      if (opt.value == value) {
        selected = opt;
        break;
      }
    }

    final isHighlighted = highlightSelected && selected != null;
    final borderColor = hasError ? AppColors.rescue : AppColors.ink;
    final borderWidth = isHighlighted || hasError ? 1.6 : 1.3;
    final triggerBg = isHighlighted ? AppColors.primary : AppColors.card;
    final displayText = selected?.label ?? label;
    final displayLeading = selected?.leading ?? leadingWhenEmpty;

    return PopupMenuButton<int>(
      tooltip: label,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      color: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      menuPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.ink, width: 1.8),
      ),
      onSelected: (idx) {
        if (idx < 0) {
          onChanged(null);
        } else if (idx < options.length) {
          onChanged(options[idx].value);
        }
      },
      itemBuilder: (_) => [
        if (allowReset)
          _menuItem(
            index: -1,
            label: resetLabel ?? 'All $label',
            isSelected: selected == null,
            leading: const Icon(
              Icons.apps_rounded,
              size: 16,
              color: AppColors.inkSoft,
            ),
            minWidth: expand ? 230 : 172,
          ),
        for (var i = 0; i < options.length; i++)
          _menuItem(
            index: i,
            label: options[i].label,
            leading: options[i].leading,
            isSelected: options[i].value == value,
            minWidth: expand ? 230 : 172,
          ),
      ],
      child: Container(
        width: expand ? double.infinity : null,
        constraints: BoxConstraints(
          minHeight: expand ? 48 : 40,
          minWidth: expand ? 0 : 124,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: expand ? 14 : 12,
          vertical: expand ? 11 : 8,
        ),
        decoration: BoxDecoration(
          color: triggerBg,
          borderRadius: BorderRadius.circular(expand ? 14 : 999),
          border: Border.all(color: borderColor, width: borderWidth),
          boxShadow: [
            BoxShadow(
              color: isHighlighted ? AppColors.ink : AppColors.line,
              offset: Offset(0, isHighlighted ? 2 : 1.5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (displayLeading != null) ...[
              displayLeading,
              const SizedBox(width: 7),
            ],
            if (expand)
              Expanded(
                child: Text(
                  displayText,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected != null
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: selected != null
                        ? AppColors.ink
                        : AppColors.inkSoft,
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 132),
                child: Text(
                  displayText,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isHighlighted
                        ? FontWeight.w800
                        : FontWeight.w700,
                    color: selected != null
                        ? AppColors.ink
                        : AppColors.inkSoft,
                  ),
                ),
              ),
            const SizedBox(width: 6),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: selected != null ? AppColors.ink : AppColors.inkSoft,
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<int> _menuItem({
    required int index,
    required String label,
    required bool isSelected,
    required double minWidth,
    Widget? leading,
  }) {
    return PopupMenuItem<int>(
      value: index,
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: minWidth, maxWidth: 260),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : AppColors.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.ink : AppColors.line,
              width: isSelected ? 1.5 : 1.1,
            ),
            boxShadow: isSelected
                ? const [
                    BoxShadow(
                      color: AppColors.ink,
                      offset: Offset(0, 1.5),
                      blurRadius: 0,
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              if (leading != null) ...[
                leading,
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (isSelected) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: AppColors.ink,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Multi-select chip group for Paw Rescue case categories ("What happened?").
class StorybookCategoryChips extends StatelessWidget {
  const StorybookCategoryChips({
    super.key,
    required this.selected,
    required this.onToggle,
  });

  final Set<String> selected;
  final void Function(String category, bool isSelected) onToggle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.sm,
      children: [
        for (final c in caseCategories.entries)
          FilterChip(
            label: Text('${c.value.$1} ${c.value.$2}'),
            selected: selected.contains(c.key),
            checkmarkColor: AppColors.ink,
            onSelected: (sel) => onToggle(c.key, sel),
          ),
      ],
    );
  }
}
