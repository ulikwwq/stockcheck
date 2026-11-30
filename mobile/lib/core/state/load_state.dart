import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/errors/app_exception.dart';
import 'package:stockcheck_mobile/features/auth/domain/models/user_model.dart';
import 'package:stockcheck_mobile/features/auth/presentation/controllers/auth_controller.dart';

enum LoadStatus { idle, loading, success, failure }

/// Generic async-resource state. Keeps the last good data while reloading or
/// after a failed refresh, so screens never blank out on pull-to-refresh.
@immutable
class LoadState<T> {
  const LoadState._(this.status, this._data, this.hasData, this.message);

  /// Nothing to load (signed out, or the resource is not available to this role).
  LoadState.idle() : this._(LoadStatus.idle, null, false, null);

  LoadState.loading() : this._(LoadStatus.loading, null, false, null);

  LoadState.success(T data) : this._(LoadStatus.success, data, true, null);

  LoadState.failure(String message)
    : this._(LoadStatus.failure, null, false, message);

  final LoadStatus status;
  final T? _data;
  final bool hasData;
  final String? message;

  /// Only valid when [hasData] is true.
  T get data => _data as T;

  /// [data] when present, otherwise `null` (safe for nullable payloads too).
  T? get dataOrNullSafe => hasData ? _data : null;

  bool get isLoading => status == LoadStatus.loading;
  bool get isFailure => status == LoadStatus.failure;
  bool get isIdle => status == LoadStatus.idle;

  LoadState<T> toLoading() =>
      LoadState<T>._(LoadStatus.loading, _data, hasData, null);

  LoadState<T> toFailure(String message) =>
      LoadState<T>._(LoadStatus.failure, _data, hasData, message);
}

/// Base class for read-only, role-aware server resources.
///
/// The notifier rebuilds (and therefore resets) whenever the signed-in user
/// changes, so cached data from one account/tenant can never be shown to
/// another. A generation counter additionally discards responses that were
/// requested for a previous user.
abstract class LoadNotifier<T> extends Notifier<LoadState<T>> {
  int _generation = 0;

  /// Fetches the resource from the backend.
  Future<T> fetch();

  /// Whether this resource exists for [user]'s role. Disabled resources are
  /// never requested.
  bool isEnabledFor(UserModel user) => true;

  @override
  LoadState<T> build() {
    _generation++;
    final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
    final user = ref.read(authControllerProvider).user;
    if (userId == null || user == null || !isEnabledFor(user)) {
      return LoadState<T>.idle();
    }
    Future.microtask(load);
    return LoadState<T>.loading();
  }

  Future<void> load() async {
    final user = ref.read(authControllerProvider).user;
    if (user == null || !isEnabledFor(user)) return;

    final generation = _generation;
    state = state.toLoading();
    try {
      final data = await fetch();
      if (!ref.mounted || generation != _generation) return;
      state = LoadState<T>.success(data);
    } on AppException catch (e) {
      if (!ref.mounted || generation != _generation) return;
      state = state.toFailure(e.message);
    } catch (_) {
      if (!ref.mounted || generation != _generation) return;
      state = state.toFailure('Не удалось загрузить данные');
    }
  }
}
