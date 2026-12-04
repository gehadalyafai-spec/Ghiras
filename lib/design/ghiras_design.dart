import 'dart:math' as math;
import 'package:flutter/material.dart';

const _forest = Color(0xFF173D32);
const _gold = Color(0xFFDBC58F);
const _muted = Color(0xFF647468);

/// Original vector identity. No network images or external fonts.
class GhirasArtwork extends StatelessWidget {
  const GhirasArtwork({super.key});
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: const ColoredBox(
      color: Color(0xFF285348),
      child: CustomPaint(painter: _BotanicalPainter(), child: Center(child: Icon(Icons.spa_outlined, size: 26, color: _gold))),
    ),
  );
}

class _BotanicalPainter extends CustomPainter {
  const _BotanicalPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x337FC6A2)..style = PaintingStyle.stroke..strokeWidth = 1.1;
    final center = Offset(size.width * .7, size.height * .64);
    for (var i = 1; i <= 7; i++) {
      canvas.drawCircle(center, math.min(size.width, size.height) * i / 8, paint);
    }
    final stem = Path()..moveTo(size.width * .77, size.height)..quadraticBezierTo(size.width * .58, size.height * .48, size.width * .88, size.height * .04);
    canvas.drawPath(stem, paint);
    for (var i = 0; i < 4; i++) {
      final y = size.height * (.24 + .14 * i);
      final x = size.width * (.81 - .025 * i);
      final leaf = Path()..moveTo(x,y)..quadraticBezierTo(x - size.width*.24,y - size.height*.18,x - size.width*.26,y - size.height*.03)..quadraticBezierTo(x - size.width*.15,y + size.height*.05,x,y);
      canvas.drawPath(leaf, paint);
    }
  }
  @override
  bool shouldRepaint(covariant _BotanicalPainter oldDelegate) => false;
}

class GhirasHero extends StatelessWidget {
  const GhirasHero({super.key, required this.onImport});
  final VoidCallback? onImport;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(30),
    child: Material(
      color: _forest,
      child: Stack(children: [
        const Positioned.fill(child: CustomPaint(painter: _BotanicalPainter())),
        Padding(
          padding: const EdgeInsets.all(26),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [Icon(Icons.spa_outlined, color: _gold, size: 23), SizedBox(width: 8), Text('غراس القلوب', style: TextStyle(color: _gold, fontWeight: FontWeight.w600))]),
            const SizedBox(height: 25),
            const Text('للقلب نصيب من يومك', style: TextStyle(color: Colors.white, fontSize: 32, height: 1.45, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            const Text('كلمات تذكّرك بالله، وتعيد إلى يومك سكينته.', style: TextStyle(color: Color(0xFFE1E8DE), fontSize: 16, height: 1.8)),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onImport,
              icon: const Icon(Icons.headphones),
              style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: _forest, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14)),
              label: const Text('جرّب الاستماع', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 20),
            const Text('بلا إعلانات  •  بلا موسيقى  •  بلا مقابل', style: TextStyle(color: _gold, fontSize: 12)),
          ]),
        ),
      ]),
    ),
  );
}

class GhirasSection extends StatelessWidget {
  const GhirasSection({super.key, required this.title, required this.subtitle, this.action, this.onAction});
  final String title, subtitle;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: _forest)),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(color: _muted, fontSize: 13)),
    ])),
    if (action != null && onAction != null) TextButton(onPressed: onAction, child: Text(action!)),
  ]);
}

class GhirasCategories extends StatelessWidget {
  const GhirasCategories({super.key});
  static const entries = <(String, IconData, Color)>[
    ('رقائق القلوب', Icons.favorite_border, Color(0xFFE6EAE0)),
    ('التوبة والإنابة', Icons.refresh, Color(0xFFF0E5D1)),
    ('تزكية النفس', Icons.spa_outlined, Color(0xFFE6EAE0)),
    ('أسماء الله الحسنى', Icons.auto_awesome_outlined, Color(0xFFE9E5EE)),
    ('اليوم الآخر', Icons.wb_twilight, Color(0xFFF0E5D1)),
    ('السيرة والقدوات', Icons.menu_book_outlined, Color(0xFFE3EBED)),
    ('الصبر والابتلاء', Icons.volunteer_activism_outlined, Color(0xFFE9E5EE)),
    ('مجالس العلم', Icons.school_outlined, Color(0xFFE3EBED)),
  ];
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, bounds) {
    final cols = bounds.maxWidth >= 780 ? 4 : bounds.maxWidth >= 280 ? 2 : 1;
    final width = (bounds.maxWidth - (cols - 1) * 10) / cols;
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (final (title, icon, color) in entries)
        SizedBox(width: width, child: Material(
          color: color, borderRadius: BorderRadius.circular(21),
          child: InkWell(
            borderRadius: BorderRadius.circular(21),
            onTap: () => showModalBottomSheet<void>(
              context: context, useSafeArea: true,
              builder: (context) => SafeArea(child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(icon, color: _forest, size: 36),
                  const SizedBox(height: 15),
                  Text(title, style: const TextStyle(fontSize: 25, color: _forest, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  const Text('هذا القسم قيد الإعداد. ستظهر الحلقات هنا بعد اعتماد المحتوى وحقوق نشره.'),
                  const SizedBox(height: 16),
                  OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('رجوع')),
                ]),
              )),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, size: 26, color: _forest),
                const SizedBox(height: 14),
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _forest)),
              ]),
            ),
          ),
        )),
    ]);
  });
}

class GhirasEmpty extends StatelessWidget {
  const GhirasEmpty({super.key, required this.onImport});
  final VoidCallback? onImport;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFE5E3D9))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.library_music_outlined, color: _forest, size: 30),
      const SizedBox(height: 12),
      const Text('ابدأ مجلسك الأول', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: _forest)),
      const SizedBox(height: 8),
      const Text('أضف ملفًا صوتيًا تملك حق استخدامه لتجربة المشغل.'),
      const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: onImport, icon: const Icon(Icons.add), label: const Text('إضافة ملفات')),
    ]),
  );
}

/// Responsive native navigation retains accessibility semantics and focus.
class GhirasNavigation extends StatelessWidget {
  const GhirasNavigation({super.key, required this.index, required this.onSelected, required this.destinations});
  final int index;
  final ValueChanged<int> onSelected;
  final List<NavigationDestination> destinations;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: NavigationBar(
          backgroundColor: const Color(0xFFECEEE5),
          indicatorColor: const Color(0xFFD5E2D4),
          elevation: 0,
          height: 70,
          animationDuration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 260),
          selectedIndex: index,
          onDestinationSelected: onSelected,
          destinations: destinations,
        ),
      ),
    ),
  );
}
