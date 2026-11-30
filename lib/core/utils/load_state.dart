import 'package:get/get.dart';

import '../../data/repositories/discovery_repository.dart';

enum LoadStatus { loading, success, empty, error }

/// Reusable loading/success/empty/error holder for controllers.
class LoadState<T> {
  final status = LoadStatus.loading.obs;
  final data = Rxn<T>();
  final error = RxnString();

  /// Runs [task]; [isEmpty] decides between success and empty.
  Future<void> run(Future<T> Function() task, {bool Function(T value)? isEmpty}) async {
    status.value = LoadStatus.loading;
    error.value = null;
    try {
      final value = await task();
      data.value = value;
      status.value = (isEmpty?.call(value) ?? false) ? LoadStatus.empty : LoadStatus.success;
    } on RepositoryException catch (e) {
      error.value = e.message;
      status.value = LoadStatus.error;
    } catch (_) {
      error.value = 'Something went wrong. Please try again.';
      status.value = LoadStatus.error;
    }
  }
}
