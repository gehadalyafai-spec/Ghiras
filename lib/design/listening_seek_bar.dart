import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

/// Preview scrubbing locally; issue one seek only when the gesture ends.
class ListeningSeekBar extends StatefulWidget {
  const ListeningSeekBar({super.key, required this.player, required this.formatTime});
  final AudioPlayer player;
  final String Function(Duration) formatTime;
  @override
  State<ListeningSeekBar> createState() => _ListeningSeekBarState();
}

class _ListeningSeekBarState extends State<ListeningSeekBar> {
  double? _dragMs;
  bool _seeking = false;

  Future<void> _commit(double value) async {
    if (_seeking) return;
    setState(() { _seeking = true; _dragMs = value; });
    try {
      await widget.player.seek(Duration(milliseconds: value.round())).timeout(const Duration(seconds: 10));
    } catch (error) {
      debugPrint('[Ghiras/audio] seek: $error');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر الانتقال إلى هذا الموضع.')));
    } finally {
      if (mounted) setState(() { _seeking = false; _dragMs = null; });
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Duration?>(
    stream: widget.player.durationStream,
    initialData: widget.player.duration,
    builder: (context, duration) => StreamBuilder<Duration>(
      stream: widget.player.positionStream,
      initialData: widget.player.position,
      builder: (context, position) {
        final total = duration.data ?? Duration.zero;
        final actual = position.data ?? Duration.zero;
        final max = total.inMilliseconds > 0 ? total.inMilliseconds.toDouble() : 1.0;
        final value = (_dragMs ?? actual.inMilliseconds.toDouble()).clamp(0.0, max).toDouble();
        final enabled = total > Duration.zero && !_seeking;
        return Directionality(
          textDirection: TextDirection.ltr,
          child: Column(children: [
            Slider(
              value: value, max: max,
              activeColor: const Color(0xFFDBC58F), inactiveColor: Colors.white24,
              onChanged: enabled ? (v) => setState(() => _dragMs = v) : null,
              onChangeEnd: enabled ? _commit : null,
              semanticFormatterCallback: (v) => widget.formatTime(Duration(milliseconds: v.round())),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(widget.formatTime(Duration(milliseconds: value.round())), style: const TextStyle(color: Colors.white70)),
              Text(widget.formatTime(total), style: const TextStyle(color: Colors.white70)),
            ]),
          ]),
        );
      },
    ),
  );
}
