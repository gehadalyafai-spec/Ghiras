import 'package:flutter/material.dart';
import '../data/app_preferences.dart';
import 'ghiras_theme.dart';
import 'ghiras_fonts.dart';

class GhirasSettingsPage extends StatefulWidget {
  const GhirasSettingsPage({super.key, required this.preferences, required this.onChanged,
    required this.backgroundActive, required this.catalogConfigured});
  final AppPreferences preferences;
  final ValueChanged<AppPreferences> onChanged;
  final bool backgroundActive, catalogConfigured;

  @override
  State<GhirasSettingsPage> createState() => _GhirasSettingsPageState();
}

class _GhirasSettingsPageState extends State<GhirasSettingsPage> {
  late AppPreferences _value = widget.preferences;
  void _change(AppPreferences next) {
    setState(() => _value = next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الإعدادات')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      Text('المظهر', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: GhirasTheme.ink(context))),
      const SizedBox(height: 8),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('اختر المظهر الذي يريحك'),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (mode, label, icon) in const [
              (GhirasAppearance.system, 'النظام', Icons.settings_brightness),
              (GhirasAppearance.light, 'نهاري', Icons.light_mode_outlined),
              (GhirasAppearance.dark, 'ليلي', Icons.dark_mode_outlined),
            ]) ChoiceChip(
              avatar: Icon(icon, size: 18),
              label: Text(label), selected: _value.appearance == mode,
              onSelected: (_) => _change(_value.copyWith(appearance: mode)),
            ),
          ]),
        ],
      ))),
      Card(child: SwitchListTile(
        secondary: const Icon(Icons.animation_outlined),
        title: const Text('تقليل الحركة'),
        subtitle: const Text('تقليل انتقالات غراس والحركات الزخرفية'),
        value: _value.reduceMotion,
        onChanged: (enabled) => _change(_value.copyWith(reduceMotion: enabled)),
      )),
      Card(child: ListTile(
        leading: const Icon(Icons.text_fields),
        title: const Text('الخط العربي'),
        subtitle: Text(GhirasFonts.available ? 'تجوال — مضمّن ويعمل دون إنترنت' : 'خط النظام — لم تُجهّز ملفات تجوال بعد'),
      )),
      const SizedBox(height: 22),
      Text('الاستماع والاتصال', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: GhirasTheme.ink(context))),
      const SizedBox(height: 8),
      Card(child: ListTile(
        leading: const Icon(Icons.headphones_outlined),
        title: const Text('تكامل تشغيل الخلفية'),
        subtitle: Text(widget.backgroundActive ? 'تمت تهيئة جلسة الوسائط' : 'غير مفعّل في جلسة التشغيل الحالية'),
      )),
      Card(child: ListTile(
        leading: const Icon(Icons.cloud_outlined),
        title: const Text('المكتبة العامة'),
        subtitle: Text(widget.catalogConfigured ? 'تم تحديد عنوان الخادم' : 'لم يُحدد عنوان الخادم بعد'),
      )),
      const SizedBox(height: 22),
      Text('عن غراس', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: GhirasTheme.ink(context))),
      const SizedBox(height: 8),
      Card(child: ListTile(leading: const Icon(Icons.description_outlined), title: const Text('تراخيص المصادر المفتوحة'), onTap: () => showLicensePage(context: context, applicationName: 'غِراس'))),
      const Card(child: Padding(padding: EdgeInsets.all(18), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('غِراس', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('مكتبة صوتية إيمانية بلا إعلانات أو موسيقى أو مقابل.'),
          SizedBox(height: 8),
          Text('تُحفظ مكتبتك وفوائدك وإعداداتك على هذا الجهاز. لا يتطلب التطبيق حسابًا للاستماع.'),
        ],
      ))),
    ])),
  );
}
