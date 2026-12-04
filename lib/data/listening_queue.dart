/// An in-memory ordered queue. Manual playback clears it.
class ListeningQueue {
  List<String> _ids = const [];
  String? _name;
  String? get name => _name;
  bool get active => _ids.isNotEmpty;

  void start(String name, Iterable<String> ids) {
    _ids = ids.toSet().toList();
    _name = _ids.isEmpty ? null : name;
  }

  int position(String id) => _ids.indexOf(id);
  int get length => _ids.length;

  String? nextAfter(String id) {
    final index = position(id);
    return index >= 0 && index + 1 < _ids.length ? _ids[index + 1] : null;
  }

  void remove(String id) {
    _ids.removeWhere((item) => item == id);
    if (_ids.isEmpty) clear();
  }

  void clear() {
    _ids = const [];
    _name = null;
  }
}
