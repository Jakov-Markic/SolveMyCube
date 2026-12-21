import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/widgets/app_top_bar.dart';
import '../../../app/widgets/mode_switch.dart';
import '../../../app/widgets/surface_card.dart';
import '../application/settings_controller.dart';
import '../data/settings_repository.dart';

/// Body fonts offered in Settings (only the body text changes).
const List<String> kBodyFonts = ['Roboto', 'sans-serif', 'Courier', 'Times New Roman'];

/// 10 Settings: Appearance (theme, font, language), Solver, Advanced.
///
/// [highlightSolver] is set when the page is opened from a "Change in
/// Settings" link: the page is then its own route with a back button, and
/// the solver box is scrolled into view and highlighted.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, this.highlightSolver = false});

  final bool highlightSolver;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).settings;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.settings;
        return Scaffold(
          appBar: AppTopBar(title: 'Settings', large: !highlightSolver),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.lg),
            children: [
              const SectionLabel('Appearance'),
              const SizedBox(height: AppSpacing.sm),
              _Appearance(controller: controller, settings: s),
              const SizedBox(height: AppSpacing.md),
              const SectionLabel('Solver'),
              const SizedBox(height: AppSpacing.sm),
              _SolverBox(
                selected: s.solver,
                highlight: highlightSolver,
                onChanged: controller.setSolver,
              ),
              const SizedBox(height: AppSpacing.md),
              const SectionLabel('Advanced'),
              const SizedBox(height: AppSpacing.sm),
              SurfaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.videocam_outlined),
                      title: const Text('Camera debug overlay'),
                      subtitle: const Text('Show detection boxes and confidence'),
                      value: s.cameraDebug,
                      onChanged: controller.setCameraDebug,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: const Text('About SolveMyCube'),
                      trailing: const Text('v0.1.0'),
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: 'SolveMyCube',
                        applicationVersion: '0.1.0',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Appearance extends StatelessWidget {
  const _Appearance({required this.controller, required this.settings});

  final SettingsController controller;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                const Row(spacing: 14, children: [Icon(Icons.dark_mode_outlined), Text('Theme')]),
                ModeSwitch<ThemeMode>(
                  value: settings.themeMode,
                  onChanged: controller.setThemeMode,
                  options: const [
                    ModeOption(ThemeMode.system, 'System'),
                    ModeOption(ThemeMode.light, 'Light'),
                    ModeOption(ThemeMode.dark, 'Dark'),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.font_download_outlined),
            title: const Text('Font'),
            subtitle: const Text('Applies to body text'),
            trailing: DropdownButton<String>(
              value: kBodyFonts.contains(settings.fontFamily)
                  ? settings.fontFamily
                  : kBodyFonts.first,
              underline: const SizedBox.shrink(),
              items: [for (final f in kBodyFonts) DropdownMenuItem(value: f, child: Text(f))],
              onChanged: (f) {
                if (f != null) controller.setFontFamily(f);
              },
            ),
          ),
          const Divider(height: 1),
          const ListTile(
            leading: Icon(Icons.translate),
            title: Text('Language'),
            subtitle: Text('Croatian is coming'),
            trailing: Text('English'),
          ),
        ],
      ),
    );
  }
}

/// Solve method as one box with a dropdown. When [highlight] is set the
/// box is scrolled into view and its border pulses a few times, then stays
/// in the primary colour until a method is picked.
class _SolverBox extends StatefulWidget {
  const _SolverBox({required this.selected, required this.highlight, required this.onChanged});

  final SolverChoice selected;
  final bool highlight;
  final ValueChanged<SolverChoice> onChanged;

  @override
  State<_SolverBox> createState() => _SolverBoxState();
}

class _SolverBoxState extends State<_SolverBox> with SingleTickerProviderStateMixin {
  static const int _pulses = 3;

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  late bool _highlighted = widget.highlight;

  @override
  void initState() {
    super.initState();
    if (!_highlighted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await Scrollable.ensureVisible(
        context,
        alignment: 0.3,
        duration: const Duration(milliseconds: 300),
      );
      for (var i = 0; i < _pulses && mounted; i++) {
        await _pulse.forward(from: 0);
        if (mounted) await _pulse.reverse();
      }
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _pick(SolverChoice? choice) {
    if (choice == null) return;
    setState(() => _highlighted = false);
    widget.onChanged(choice);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) => DecoratedBox(
        // Outer glow that grows with the pulse; the card keeps its own
        // primary border while highlighted.
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: [
            if (_highlighted)
              BoxShadow(
                color: scheme.primary.withValues(alpha: 0.45 * _pulse.value),
                blurRadius: 12,
                spreadRadius: 4 * _pulse.value,
              ),
          ],
        ),
        child: child,
      ),
      child: SurfaceCard(
        key: const ValueKey('solver-box'),
        emphasised: _highlighted,
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          spacing: 14,
          children: [
            Icon(Icons.route, color: scheme.onSurfaceVariant),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text('Solve method', style: text.labelLarge),
                  Text(widget.selected.subtitle, style: text.bodySmall),
                ],
              ),
            ),
            DropdownButton<SolverChoice>(
              value: widget.selected,
              underline: const SizedBox.shrink(),
              borderRadius: BorderRadius.circular(AppRadius.md),
              selectedItemBuilder: (_) => [
                for (final solver in SolverChoice.values)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(solver.shortName, style: text.labelLarge),
                  ),
              ],
              items: [
                for (final solver in SolverChoice.values)
                  DropdownMenuItem(
                    value: solver,
                    enabled: solver.isAvailable,
                    child: Text(
                      solver.isAvailable ? solver.title : '${solver.title} · soon',
                      style: solver.isAvailable ? null : TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
              ],
              onChanged: _pick,
            ),
          ],
        ),
      ),
    );
  }
}
