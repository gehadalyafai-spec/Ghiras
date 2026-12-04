import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/data/public_resume.dart';

void main() {
  test('public bookmarks are isolated by origin and bounded', () {
    final positions = <String, int>{'local': 50};
    final key = PublicResume.keyFor('https://catalog.example/v1/audio/one')!;
    PublicResume.update(positions, key, 10000);
    expect(PublicResume.read(positions, 'https://catalog.example/v1/audio/one'), 10000);
    expect(PublicResume.read(positions, 'https://other.example/v1/audio/one'), 0);
    expect(PublicResume.keyFor('https://catalog.example/v1/audio/../secret'), isNull);
    expect(PublicResume.keyFor('https://user:secret@catalog.example/v1/audio/one'), isNull);
    for (var i = 0; i < 510; i++) {
      PublicResume.update(positions, PublicResume.keyFor('https://catalog.example/v1/audio/id$i')!, 100);
    }
    expect(positions.keys.where(PublicResume.validKey).length, 500);
    expect(positions['local'], 50);
    expect(positions.containsKey(key), isFalse);
    final last = PublicResume.keyFor('https://catalog.example/v1/audio/id509')!;
    PublicResume.update(positions, last, 0);
    expect(positions.containsKey(last), isFalse);
  });
}
