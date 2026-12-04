import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'ghiras_theme.dart';

const _forest = Color(0xFF173D32);
const _gold = Color(0xFFDBC58F);

/// Original geometric and botanical covers, generated entirely offline.
class GhirasArtwork extends StatelessWidget {
  const GhirasArtwork({super.key, this.seed = '', this.category = '', this.title = ''});
  final String seed, category, title;

  static int variantFor(String seed, String category) {
    final known = GhirasCategories.entries.indexWhere((item) => item.$1 == category);
    if (known >= 0) return known;
    var hash = 0;
    for (final code in seed.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return hash % 8;
  }

  @override
  Widget build(BuildContext context) {
    final variant = variantFor(seed, category);
    const colors = [
      (Color(0xFF224D3E), Color(0xFF112A25)),
      (Color(0xFF735A36), Color(0xFF382F22)),
      (Color(0xFF47644D), Color(0xFF20392C)),
      (Color(0xFF484967), Color(0xFF27283C)),
      (Color(0xFF5F5548), Color(0xFF302A26)),
      (Color(0xFF38596A), Color(0xFF1F3444)),
      (Color(0xFF5C4659), Color(0xFF352936)),
      (Color(0xFF46625F), Color(0xFF243C3A)),
      (Color(0xFF315B58), Color(0xFF132E36)),
    ];
    final palette = colors[variant];
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: LayoutBuilder(builder: (context, bounds) {
        final side = math.min(bounds.maxWidth, bounds.maxHeight);
        final large = side >= 160;
        return DecoratedBox(
          decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topRight, end: Alignment.bottomLeft,
            colors: [palette.$1, palette.$2],
          )),
          child: CustomPaint(
            painter: _CoverPainter(variant),
            child: Center(child: Padding(
              padding: EdgeInsets.all(large ? 18 : 4),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(GhirasCategories.entries[variant].$2,
                  size: (side * (large ? .20 : .48)).clamp(16.0, 60.0).toDouble(), color: _gold),
                if (large && title.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 18, height: 1.3, fontWeight: FontWeight.bold)),
                ],
              ]),
            )),
          ),
        );
      }),
    );
  }
}

class _CoverPainter extends CustomPainter {
  const _CoverPainter(this.variant);
  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final paint = Paint()
      ..color = const Color(0x55DBC58F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(.65, side / 180);
    final center = Offset(size.width / 2, size.height / 2);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (variant.isEven) {
      for (var i = 0; i < 4; i++) {
        final radius = side * (.32 + i * .10);
        canvas.drawCircle(Offset.zero, radius, paint);
      }
      for (var i = 0; i < 8; i++) {
        canvas.save();
        canvas.rotate(i * math.pi / 4);
        final path = Path()
          ..moveTo(0, -side * .34)
          ..quadraticBezierTo(side * .12, -side * .43, 0, -side * .55)
          ..quadraticBezierTo(-side * .12, -side * .43, 0, -side * .34);
        canvas.drawPath(path, paint);
        canvas.restore();
      }
    } else {
      for (var i = 0; i < 3; i++) {
        final edge = side * (.74 + i * .16);
        canvas.save();
        canvas.rotate(math.pi / 4);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: edge, height: edge), Radius.circular(side * .08)), paint);
        canvas.restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CoverPainter oldDelegate) => variant != oldDelegate.variant;
}

class _BotanicalPainter extends CustomPainter {
  const _BotanicalPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height);
    final paint = Paint()
      ..color = const Color(0x448DCAA7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(.8, scale / 200);
    final center = Offset(size.width * .76, size.height * .74);
    for (var i = 1; i <= 5; i++) {
      canvas.drawCircle(center, scale * i / 7, paint);
    }
    canvas.save();
    canvas.translate(size.width * .22, size.height * .92);
    canvas.rotate(-.15);
    final stem = Path()..moveTo(0, 0)..quadraticBezierTo(scale * .22, -scale * .38, scale * .12, -scale * .83);
    canvas.drawPath(stem, paint);
    for (var i = 0; i < 4; i++) {
      final y = -scale * (.17 + .15 * i);
      final x = scale * (.09 + .015 * i);
      final sign = i.isEven ? 1.0 : -1.0;
      final leaf = Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + sign * scale * .26, y - scale * .13, x + sign * scale * .28, y - scale * .22)
        ..quadraticBezierTo(x + sign * scale * .04, y - scale * .22, x, y);
      canvas.drawPath(leaf, paint);
    }
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _BotanicalPainter oldDelegate) => false;
}

class GhirasHero extends StatelessWidget {
  const GhirasHero({super.key, required this.onImport, this.actionLabel = 'أضف صوتية'});
  final VoidCallback? onImport;
  final String actionLabel;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(26),
    child: Material(
      color: _forest,
      child: Stack(children: [
        const Positioned.fill(child: CustomPaint(painter: _BotanicalPainter())),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.spa_outlined, color: _gold, size: 20),
              SizedBox(width: 8),
              Flexible(child: Text('غراس القلوب', style: TextStyle(color: _gold, fontWeight: FontWeight.w600, fontSize: 12))),
            ]),
            const SizedBox(height: 8),
            const Text('للقلب نصيب من يومك', style: TextStyle(color: Colors.white, fontSize: 26, height: 1.25, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('كلمات تذكّرك بالله، وتعيد إلى يومك سكينته.', style: TextStyle(color: Color(0xFFE1E8DE), fontSize: 13, height: 1.5)),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onImport,
              icon: const Icon(Icons.headphones, size: 18),
              style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: _forest),
              label: Text(actionLabel, style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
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
      Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: GhirasTheme.ink(context))),
      const SizedBox(height: 4),
      Text(subtitle, style: TextStyle(color: GhirasTheme.muted(context), fontSize: 13)),
    ])),
    if (action != null && onAction != null) TextButton(onPressed: onAction, child: Text(action!)),
  ]);
}

class GhirasCategories extends StatelessWidget {
  const GhirasCategories({super.key, this.compact = false, this.onSelected});
  final bool compact;
  final ValueChanged<String>? onSelected;
  static const entries = <(String, IconData, Color, String)>[
    ('رقائق القلوب', Icons.favorite_border, Color(0xFFE1E9DC), 'حياة القلب'),
    ('التوبة والإنابة', Icons.refresh, Color(0xFFF0E5D1), 'العودة إلى الله'),
    ('تزكية النفس', Icons.spa_outlined, Color(0xFFE1E9DC), 'رحلة الإصلاح'),
    ('أسماء الله الحسنى', Icons.auto_awesome_outlined, Color(0xFFE9E5EE), 'معرفة الله'),
    ('اليوم الآخر', Icons.wb_twilight, Color(0xFFF0E5D1), 'زاد للآخرة'),
    ('السيرة والقدوات', Icons.menu_book_outlined, Color(0xFFE3EBED), 'سير ومواقف'),
    ('الصبر والابتلاء', Icons.volunteer_activism_outlined, Color(0xFFE9E5EE), 'الثبات واليقين'),
    ('مجالس العلم', Icons.school_outlined, Color(0xFFE3EBED), 'زاد المعرفة'),
    ('القرآن حياة القلوب', Icons.auto_stories_outlined, Color(0xFFDCECE5), 'تدبر وهدايات'),
  ];

  void _open(BuildContext context, String title, IconData icon, String subtitle) {
    showModalBottomSheet<void>(
      context: context, useSafeArea: true, showDragHandle: true,
      builder: (context) => SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: GhirasTheme.ink(context), size: 36),
          const SizedBox(height: 10),
          Text(title, style: TextStyle(fontSize: 23, color: GhirasTheme.ink(context), fontWeight: FontWeight.bold)),
          Text(subtitle, style: TextStyle(color: GhirasTheme.muted(context))),
          const SizedBox(height: 12),
          const Text('هذا القسم قيد الإعداد. ستظهر الحلقات هنا بعد اعتماد المحتوى وحقوق نشره.'),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('رجوع')),
        ]),
      )),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, bounds) {
    final cols = bounds.maxWidth >= 780 ? 4 : bounds.maxWidth >= 260 ? 2 : 1;
    final width = (bounds.maxWidth - (cols - 1) * 8) / cols;
    final items = compact ? entries.take(4) : entries;
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final (title, icon, color, subtitle) in items)
        SizedBox(width: width, child: Material(
          color: GhirasTheme.dark(context) ? Color.lerp(const Color(0xFF172B24), color, .12)! : color, borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              if (onSelected != null) { onSelected!(title); } else { _open(context, title, icon, subtitle); }
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(icon, size: 23, color: GhirasTheme.ink(context)),
                  const Spacer(),
                  Icon(Icons.chevron_left, size: 17, color: GhirasTheme.muted(context)),
                ]),
                const SizedBox(height: 10),
                Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: GhirasTheme.ink(context))),
                if (!compact) ...[
                  const SizedBox(height: 3),
                  Text(subtitle, style: TextStyle(fontSize: 11, color: GhirasTheme.muted(context))),
                ],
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
    decoration: BoxDecoration(color: GhirasTheme.tile(context), borderRadius: BorderRadius.circular(22), border: Border.all(color: Theme.of(context).dividerColor)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.library_music_outlined, color: GhirasTheme.ink(context), size: 30),
      const SizedBox(height: 12),
      Text('ابدأ مجلسك الأول', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: GhirasTheme.ink(context))),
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
          backgroundColor: Theme.of(context).navigationBarTheme.backgroundColor,
          indicatorColor: Theme.of(context).navigationBarTheme.indicatorColor,
          elevation: 0,
          height: 60,
          animationDuration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 260),
          selectedIndex: index,
          onDestinationSelected: onSelected,
          destinations: destinations,
        ),
      ),
    ),
  );
}
