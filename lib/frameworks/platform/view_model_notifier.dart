import 'package:flutter/foundation.dart';
import 'package:hexa_adapters/hexa_adapters.dart';

/// Turns a view model of layer 3 (pure Dart) into a Flutter [ChangeNotifier]
/// (Adapter), so a widget can watch it with `ListenableBuilder`.
final class ViewModelNotifier extends ChangeNotifier {
  ViewModelNotifier(this._viewModel) {
    _viewModel.addListener(_forward);
  }

  final IObservable _viewModel;

  void _forward() => notifyListeners();

  @override
  void dispose() {
    _viewModel.removeListener(_forward);
    super.dispose();
  }
}
