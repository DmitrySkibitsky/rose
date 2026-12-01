import 'package:material_ui/material_ui.dart';

/// Scales the whole interface by [scale]: layout happens in a smaller
/// logical space that is then magnified, and the reported device pixel
/// ratio grows by the same factor. Everything is drawn at the final
/// resolution, so text stays sharp, and code that rasterizes for the
/// device pixel ratio (the grid's glyph atlas) renders at the true pixel
/// size.
class UiScale extends StatelessWidget {
  const UiScale({super.key, required this.scale, required this.child});

  /// The available steps, as in the settings.
  static const steps = [0.8, 0.9, 1.0, 1.1, 1.25, 1.5, 1.75, 2.0];

  final double scale;
  final Widget child;

  /// The next step up (`+1`) or down (`-1`) from [scale].
  static double step(double scale, int direction) {
    final index = steps.indexWhere((s) => s >= scale - 0.001);
    final current = index < 0 ? steps.length - 1 : index;
    return steps[(current + direction).clamp(0, steps.length - 1)];
  }

  // The same widget structure at every scale, 1 included: a different one
  // would rebuild the whole app and lose its state (open tabs, editors).
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        size: media.size / scale,
        devicePixelRatio: media.devicePixelRatio * scale,
        padding: media.padding / scale,
        viewPadding: media.viewPadding / scale,
        viewInsets: media.viewInsets / scale,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: constraints.maxWidth / scale,
            height: constraints.maxHeight / scale,
            child: child,
          ),
        ),
      ),
    );
  }
}
