import 'package:flutter/foundation.dart';

import '../../adapters/presentation/observable_view_model.dart';

/// GoF Adapter (ADR-0004): turns a pure Dart [IObservableViewModel] (layer 3)
/// into a Flutter [ChangeNotifier] (layer 4), so widgets can use
/// `ListenableBuilder` without the view model importing Flutter.
class ViewModelNotifier extends ChangeNotifier {
  ViewModelNotifier(this._viewModel) {
    _viewModel.addListener(_forward);
  }

  final IObservableViewModel _viewModel;

  void _forward() => notifyListeners();

  @override
  void dispose() {
    _viewModel.removeListener(_forward);
    super.dispose();
  }
}
