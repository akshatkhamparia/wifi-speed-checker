import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/utils/load_state.dart';
import '../../data/models/summaries.dart';
import '../../data/repositories/discovery_repository.dart';

/// Named to avoid clashing with Flutter's SearchController.
class AppSearchController extends GetxController {
  AppSearchController(this._repo);

  final DiscoveryRepository _repo;

  final textController = TextEditingController();
  final query = ''.obs;
  final state = LoadState<SearchResults>();

  @override
  void onInit() {
    super.onInit();
    debounce(query, (_) => search(), time: const Duration(milliseconds: 300));
  }

  bool get hasQuery => query.value.trim().isNotEmpty;

  void setQuery(String q) {
    if (textController.text != q) {
      textController.value = TextEditingValue(
        text: q,
        selection: TextSelection.collapsed(offset: q.length),
      );
    }
    query.value = q;
  }

  Future<void> search() async {
    if (!hasQuery) return;
    await state.run(() => _repo.search(query.value), isEmpty: (r) => r.isEmpty);
  }

  @override
  void onClose() {
    textController.dispose();
    super.onClose();
  }
}
