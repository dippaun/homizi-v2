import 'package:material_ui/material_ui.dart';
import 'package:homizi/config/app_config.dart';
import 'package:homizi/state/homizi_store.dart';
import 'package:homizi/theme/homizi_colors.dart';
import 'package:homizi/theme/homizi_theme.dart';

class HomiziScope extends InheritedNotifier<HomiziStore> {
  const HomiziScope({
    required HomiziStore store,
    required super.child,
    super.key,
  }) : super(notifier: store);

  static HomiziStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<HomiziScope>();
    return scope!.notifier!;
  }
}

class PhoneFrame extends StatelessWidget {
  const PhoneFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: HomiziColors.soft,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: HomiziSpace.frame),
          child: child,
        ),
      ),
    );
  }
}

class HomiziPage extends StatelessWidget {
  const HomiziPage({
    required this.title,
    required this.children,
    this.action,
    this.actionKey = 'step-continue',
    this.footer,
    this.onBack,
    this.onAction,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final String? action;
  final String actionKey;
  final Widget? footer;
  final VoidCallback? onBack;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    return PhoneFrame(
      child: Scaffold(
        backgroundColor: HomiziColors.soft,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: store.showBack
              ? IconButton(
                  key: const Key('back-button'),
                  tooltip: 'Back',
                  onPressed: onBack ?? store.back,
                  icon: const Icon(Icons.arrow_back),
                )
              : null,
          title: Text(title, style: homiziTitle.copyWith(fontSize: 18)),
        ),
        body: Column(
          children: [
            if (!store.connected) const DatabaseNotice(),
            if (store.banner != null) BannerLine(text: store.banner!),
            Expanded(
              child: SingleChildScrollView(
                key: const Key('page-scroll'),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar:
            footer ??
            (action == null
                ? null
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: PrimaryButton(
                      label: action!,
                      buttonKey: actionKey,
                      busy: store.busy,
                      onPressed: onAction ?? store.continueStep,
                    ),
                  )),
      ),
    );
  }
}

class DatabaseNotice extends StatelessWidget {
  const DatabaseNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return const Material(
      color: HomiziColors.ink,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(
          databaseNotConnected,
          key: Key('database-not-connected'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: HomiziColors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class BannerLine extends StatelessWidget {
  const BannerLine({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomiziColors.orangeWash,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(
          text,
          key: const Key('confirmation-banner'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: HomiziColors.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.buttonKey = 'step-continue',
    this.busy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final String buttonKey;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: FilledButton(
        key: Key(buttonKey),
        style: FilledButton.styleFrom(
          backgroundColor: HomiziColors.primary,
          foregroundColor: HomiziColors.onPrimary,
          disabledBackgroundColor: HomiziColors.accentDisabled,
          disabledForegroundColor: HomiziColors.ink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: busy ? null : onPressed,
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(text, style: homiziTitle.copyWith(fontSize: 16)),
    );
  }
}

class FormError extends StatelessWidget {
  const FormError({super.key});

  @override
  Widget build(BuildContext context) {
    final error = HomiziScope.of(context).error;
    if (error == null || error == photoRequiredMessage) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        error,
        key: const Key('form-error'),
        style: const TextStyle(
          color: HomiziColors.danger,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class ChoiceWrap extends StatelessWidget {
  const ChoiceWrap({
    required this.group,
    required this.options,
    required this.selected,
    required this.onTap,
    this.label,
    super.key,
  });

  final String group;
  final List<String> options;
  final List<String> selected;
  final ValueChanged<String> onTap;
  final String Function(String value)? label;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          ChoiceChip(
            key: Key('chip-$group-$option'),
            label: Text(label?.call(option) ?? option),
            selected: selected.contains(option),
            labelStyle: const TextStyle(
              color: HomiziColors.ink,
              fontWeight: FontWeight.w700,
            ),
            selectedColor: HomiziColors.accentWash,
            backgroundColor: HomiziColors.white,
            side: BorderSide(
              color: selected.contains(option)
                  ? HomiziColors.orange
                  : HomiziColors.line,
              width: selected.contains(option) ? 2 : 1,
            ),
            onSelected: (_) => onTap(option),
          ),
      ],
    );
  }
}

class InkField extends StatelessWidget {
  const InkField({
    required this.fieldKey,
    required this.label,
    required this.onChanged,
    this.initial,
    this.keyboard = TextInputType.text,
    this.prefix,
    super.key,
  });

  final String fieldKey;
  final String label;
  final String? initial;
  final ValueChanged<String> onChanged;
  final TextInputType keyboard;
  final String? prefix;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: Key(fieldKey),
        initialValue: initial,
        keyboardType: keyboard,
        onChanged: onChanged,
        style: const TextStyle(color: HomiziColors.ink),
        decoration: InputDecoration(
          labelText: label,
          prefixText: prefix,
          filled: true,
          fillColor: HomiziColors.white,
          labelStyle: const TextStyle(color: HomiziColors.muted),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: HomiziColors.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: HomiziColors.orange, width: 2),
          ),
        ),
      ),
    );
  }
}

class RoleTabs extends StatelessWidget {
  const RoleTabs({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    return Material(
      color: HomiziColors.glass,
      elevation: 8,
      shadowColor: HomiziColors.shadowSoft,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: HomiziColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              for (var i = 0; i < store.tabs.length; i++)
                Expanded(
                  child: InkWell(
                    key: Key('tab-${store.tabs[i]}'),
                    onTap: () => store.setTab(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _icon(store.tabs[i]),
                            size: 20,
                            color: store.tab == i
                                ? HomiziColors.logoOrange
                                : HomiziColors.ink.withValues(alpha: 0.72),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            store.tabs[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: store.tab == i
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: store.tab == i
                                  ? HomiziColors.logoOrange
                                  : HomiziColors.ink.withValues(alpha: 0.72),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _icon(String name) {
    return switch (name) {
      'Home' => Icons.home_outlined,
      'Search' => Icons.search,
      'Chats' => Icons.chat_bubble_outline,
      'Profile' => Icons.person_outline,
      'Roommates' => Icons.groups_outlined,
      'My Listings' || 'Listings' || 'My PG' => Icons.apartment_outlined,
      'Matches' || 'Leads' || 'Enquiries' => Icons.favorite_border,
      _ => Icons.circle_outlined,
    };
  }
}

class EmptyNote extends StatelessWidget {
  const EmptyNote({required this.title, required this.body, super.key});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.home_outlined, color: HomiziColors.primary),
          const SizedBox(height: 8),
          Text(title, style: homiziTitle.copyWith(fontSize: 18)),
          const SizedBox(height: 4),
          Text(
            body,
            style: const TextStyle(color: HomiziColors.inkSoft, height: 1.35),
          ),
        ],
      ),
    );
  }
}

class SoftCard extends StatelessWidget {
  const SoftCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HomiziColors.glass,
        borderRadius: BorderRadius.circular(HomiziSpace.card),
        border: Border.all(color: HomiziColors.line),
        boxShadow: const [
          BoxShadow(
            color: HomiziColors.shadowSoft,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
