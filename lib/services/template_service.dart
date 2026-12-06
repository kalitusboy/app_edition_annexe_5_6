import 'dart:convert';
import 'package:flutter/services.dart';

/// حقل واحد مستخرج من ملف JSON الخاص بالملحق (interactive_fields)
class JsonField {
  final String id;            // معرّف فريد (مثال: Commune_03) — يفصل الحقول المكررة
  final String name;          // اسم المتغير (pdf_field_name) — نفسه مفتاح الربط
  final String type;          // "Text" أو "CheckBox"
  final double x, y, w, h;    // الموقع والأبعاد بالملليمتر
  final String? sourceValue;  // القيمة الأصلية في PDF المصدر (للمعاينة فقط)

  JsonField({
    required this.id,
    required this.name,
    required this.type,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    this.sourceValue,
  });

  factory JsonField.fromJson(Map<String, dynamic> j) {
    final r = j['rect_mm'] ?? {};
    return JsonField(
      id: (j['id'] ?? j['pdf_field_name'] ?? '').toString(),
      name: (j['pdf_field_name'] ?? '').toString(),
      type: (j['type'] ?? 'Text').toString(),
      x: ((r['x'] ?? 0) as num).toDouble(),
      y: ((r['y'] ?? 0) as num).toDouble(),
      w: ((r['width'] ?? 0) as num).toDouble(),
      h: ((r['height'] ?? 0) as num).toDouble(),
      sourceValue: j['value_in_source_pdf']?.toString(),
    );
  }

  bool get isCheckBox => type.toLowerCase().contains('check');
}

/// قالب الملحق: يُحمَّل مرة واحدة من الأصول، وهو المصدر الوحيد لأسماء المتغيرات
/// ومواقعها. لا توجد أي إحداثيات مكتوبة يدوياً في الكود بعد الآن.
class AnnexeTemplate {
  final String document;
  final double pageWidthMm;
  final double pageHeightMm;
  final List<JsonField> fields;
  final List<dynamic> vectorLayout;
  final List<dynamic> staticTextSpans;

  AnnexeTemplate({
    required this.document,
    required this.pageWidthMm,
    required this.pageHeightMm,
    required this.fields,
    required this.vectorLayout,
    required this.staticTextSpans,
  });

  static Future<AnnexeTemplate> load(String assetPath) async {
    final raw = await rootBundle.loadString(assetPath);
    final Map<String, dynamic> data = jsonDecode(raw);

    final page = (data['page'] ?? {}) as Map<String, dynamic>;
    final fields = <JsonField>[];
    for (final f in (data['interactive_fields'] ?? []) as List) {
      final jf = JsonField.fromJson(Map<String, dynamic>.from(f));
      if (jf.name.isNotEmpty) fields.add(jf);
    }

    return AnnexeTemplate(
      document: (data['document'] ?? '').toString(),
      pageWidthMm: ((page['width_mm'] ?? 210) as num).toDouble(),
      pageHeightMm: ((page['height_mm'] ?? 297) as num).toDouble(),
      fields: fields,
      vectorLayout: (data['vector_layout'] ?? []) as List<dynamic>,
      staticTextSpans: (data['static_text_spans'] ?? []) as List<dynamic>,
    );
  }

  /// أسماء المتغيرات المتوفرة في هذا القالب (مفاتيح خريطة القيم)
  List<String> get variableNames =>
      fields.map((f) => f.name).toSet().toList();

  /// الحقول من نوع CheckBox (تُملأ تلقائياً بحسب منطق الشطر)
  List<JsonField> get checkBoxFields =>
      fields.where((f) => f.isCheckBox).toList();

  bool hasVariable(String name) => fields.any((f) => f.name == name);
}
