import 'package:material_ui/material_ui.dart';

import '../../rendering/cell_images.dart';

/// Draws the whole app again when it comes back to the screen. The pictures
/// of the cells and of the texture live in the graphics memory, which Android
/// can take away from a hidden app.
class RedrawOnResume extends StatefulWidget {
  const RedrawOnResume({super.key, required this.child});

  final Widget child;

  @override
  State<RedrawOnResume> createState() => _RedrawOnResumeState();
}

class _RedrawOnResumeState extends State<RedrawOnResume>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      CellImages.clear();
      final app = context.findRenderObject();
      if (app != null) {
        _redraw(app);
      }
    }
  }

  /// The phone is short of memory. What is on the screen stays there.
  @override
  void didHaveMemoryPressure() => CellImages.clear();

  /// Every object is marked, because those that keep their own layer are not
  /// drawn again with the ones around them.
  void _redraw(RenderObject object) {
    object
      ..markNeedsPaint()
      ..visitChildren(_redraw);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
