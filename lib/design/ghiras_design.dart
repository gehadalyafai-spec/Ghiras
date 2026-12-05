import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'ghiras_theme.dart';
import 'riwaq.dart';
import 'ghiras_palette.dart';

const _gold = Riwaq.sand;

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

class GhirasHero extends StatelessWidget {
  const GhirasHero({super.key, required this.onImport, this.actionLabel = 'استكشف غراس'});
  final VoidCallback? onImport;
  final String actionLabel;
  @override
  Widget build(BuildContext context) => Riwaq.enter(context, ClipRRect(
    borderRadius: const BorderRadiusDirectional.only(topStart: Radius.circular(8), topEnd: Radius.circular(40), bottomStart: Radius.circular(8), bottomEnd: Radius.circular(8)),
    child: Material(color: GhirasColors.of(context).ink, child: Stack(children: [
      const PositionedDirectional(top: 0, bottom: 0, end: -20, width: 156, child: RiwaqArch()),
      Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('رِواق الاستماع  /  غِراس', style: TextStyle(color: Riwaq.sand, fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 18),
        const Text('للقلب\nنصيبٌ من يومك', style: TextStyle(color: Colors.white, fontSize: 32, height: 1.2, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        const Text('اختر مجلسًا يقرّبك من الله.', style: TextStyle(color: Color(0xFFD5DEE2), fontSize: 14)),
        const SizedBox(height: 20),
        FilledButton.icon(onPressed: onImport, icon: const Icon(Icons.arrow_back),
          style: FilledButton.styleFrom(backgroundColor: GhirasColors.of(context).gold, foregroundColor: GhirasColors.of(context).ink),
          label: Text(actionLabel)),
      ])),
    ])),
  ));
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
    final cols = bounds.maxWidth >= 720 ? 3 : bounds.maxWidth >= 300 ? 2 : 1;
    final width = (bounds.maxWidth - (cols - 1) * 12) / cols;
    final ordered = [entries.last, ...entries.take(entries.length - 1)];
    final items = compact ? ordered.take(4) : ordered;
    return Wrap(spacing: 12, runSpacing: 12, children: [
      for (final (index, entry) in items.indexed)
        SizedBox(width: index == 0 ? bounds.maxWidth : width, child: Material(
          color: index == 0 ? GhirasColors.of(context).ink : GhirasTheme.tile(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: index == 0 ? Colors.transparent : Theme.of(context).dividerColor)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: () {
            if (onSelected != null) { onSelected!(entry.$1); } else { _open(context, entry.$1, entry.$2, entry.$4); }
          }, child: Stack(children: [
            if (index == 0) const PositionedDirectional(top: 0, bottom: 0, end: 0, width: 100, child: RiwaqArch()),
            Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text((index + 1).toString().padLeft(2, '0'), style: TextStyle(color: index == 0 ? Riwaq.sand : GhirasTheme.muted(context), fontSize: 11)),
                const Spacer(),
                Icon(entry.$2, size: 24, color: index == 0 ? Riwaq.sand : GhirasTheme.ink(context)),
              ]),
              SizedBox(height: index == 0 ? 22 : 12),
              Text(entry.$1, style: TextStyle(fontSize: index == 0 ? 22 : 15, fontWeight: FontWeight.w800, color: index == 0 ? Colors.white : GhirasTheme.ink(context))),
              const SizedBox(height: 4),
              Text(entry.$4, style: TextStyle(fontSize: 12, color: index == 0 ? Colors.white70 : GhirasTheme.muted(context))),
            ])),
          ])),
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
      const Text('تصفّح المكتبة العامة ونزّل التسجيلات المتاحة للاستماع دون إنترنت.'),
      const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: onImport, icon: const Icon(Icons.headphones), label: const Text('تصفح المكتبة العامة')),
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
  Widget build(BuildContext context) => SafeArea(top: false, child: DecoratedBox(
    decoration: BoxDecoration(color: GhirasTheme.tile(context), border: Border(top: BorderSide(color: Theme.of(context).dividerColor))),
    child: Row(children: [
      for (final (i, d) in destinations.indexed)
        Expanded(child: Semantics(key: ValueKey('nav-$i'), selected: i == index, button: true, child: InkWell(
          onTap: () => onSelected(i),
          child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Column(mainAxisSize: MainAxisSize.min, children: [
            AnimatedContainer(duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
              width: 26, height: 3, color: i == index ? Riwaq.bronze : Colors.transparent),
            const SizedBox(height: 6),
            IconTheme(data: IconThemeData(size: 24, color: i == index ? GhirasTheme.ink(context) : GhirasTheme.muted(context)),
              child: i == index ? d.selectedIcon ?? d.icon : d.icon),
            const SizedBox(height: 4),
            Text(d.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: i == index ? FontWeight.w800 : FontWeight.w400)),
          ])),
        ))),
    ]),
  ));
}
