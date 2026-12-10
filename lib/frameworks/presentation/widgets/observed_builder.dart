import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:material_ui/material_ui.dart';

import '../../platform/view_model_notifier.dart';

/// Rebuilds [builder] every time [viewModel] notifies, so a screen reads the
/// view model's state without a `setState` of its own.
class ObservedBuilder extends StatefulWidget {
  const ObservedBuilder({
    super.key,
    required this.viewModel,
    required this.builder,
  });

  final IObservable viewModel;
  final WidgetBuilder builder;

  @override
  State<ObservedBuilder> createState() => _ObservedBuilderState();
}

class _ObservedBuilderState extends State<ObservedBuilder> {
  late ViewModelNotifier _notifier;

  @override
  void initState() {
    super.initState();
    _notifier = ViewModelNotifier(widget.viewModel);
  }

  @override
  void didUpdateWidget(ObservedBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      _notifier.dispose();
      _notifier = ViewModelNotifier(widget.viewModel);
    }
  }

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _notifier,
    builder: (context, _) => widget.builder(context),
  );
}
