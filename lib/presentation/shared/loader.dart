import 'package:asset_tree_copilot/domain/assets/asset_repository.dart';
import 'package:flutter/foundation.dart';

sealed class LoadState<T> {
  const LoadState();
}

final class Loading<T> extends LoadState<T> {
  const Loading();
}

final class Loaded<T> extends LoadState<T> {
  const Loaded(this.value);

  final T value;
}

final class LoadFailed<T> extends LoadState<T> {
  const LoadFailed(this.failure);

  final AssetDataFailure failure;
}

/// Executa uma busca e publica carregando, pronto ou falha.
final class Loader<T> extends ValueNotifier<LoadState<T>> {
  Loader(this._fetch) : super(Loading<T>());

  final Future<T> Function() _fetch;
  bool _disposed = false;

  Future<void> load() async {
    value = Loading<T>();
    LoadState<T> next;
    try {
      next = Loaded<T>(await _fetch());
    } on AssetDataException catch (error) {
      debugPrint('$error');
      next = LoadFailed<T>(error.failure);
    }
    if (!_disposed) value = next;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
