import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/data/public_activity.dart';

void main() {
  test('favorites and listening history are independent and origin scoped', () {
    const a = PublicActivityEntry(url: 'https://one.example/v1/audio/one', title: 'درس');
    const b = PublicActivityEntry(url: 'https://two.example/v1/audio/one', title: 'درس آخر');
    final store = PublicActivity();
    expect(store.toggle(a), isTrue);
    store.played(a, now: DateTime.utc(2026, 12, 5));
    store.played(b);
    expect(store.forOrigin('https://one.example', favorites: true).single.url, a.url);
    expect(store.forOrigin('https://two.example', favorites: true), isEmpty);
    final restored = PublicActivity()..restore(store.entries.map((row) => PublicActivityEntry.fromJson(row.toJson())!));
    restored.clearHistory('https://one.example');
    expect(restored.forOrigin('https://one.example', favorites: false), isEmpty);
    expect(restored.isFavorite(a.url), isTrue);
    expect(restored.forOrigin('https://two.example', favorites: false).single.url, b.url);
  });
  test('untrusted saved URL rejected', () {
    expect(PublicActivityEntry.fromJson({'url':'https://one.example/admin','title':'x'}), isNull);
  });
}
