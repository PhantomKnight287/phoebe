import 'package:phoebe/data/notify/category_notifier.dart';

class FakePoster implements NotePoster {
  bool allowed = true;
  final Map<int, CategoryNote> shown = <int, CategoryNote>{};
  final List<(int, bool)> posts = <(int, bool)>[];
  @override
  Future<bool> enabled() async => allowed;
  @override
  Future<Set<int>> active() async => shown.keys.toSet();
  @override
  Future<void> show(CategoryNote n, {required bool silent}) async {
    shown[n.id] = n;
    posts.add((n.id, silent));
  }
  final List<int> cancelled = <int>[];
  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    shown.remove(id);
  }
}
