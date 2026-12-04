import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/data/listening_queue.dart';

void main() {
  test('queue preserves order, removes duplicates, and ends without looping', () {
    final queue = ListeningQueue()..start('مجالس', ['a', 'b', 'b', 'c']);
    expect(queue.length, 3);
    expect(queue.nextAfter('a'), 'b');
    expect(queue.nextAfter('c'), isNull);
    queue.remove('b');
    expect(queue.nextAfter('a'), 'c');
    queue.clear();
    expect(queue.active, isFalse);
  });
}
