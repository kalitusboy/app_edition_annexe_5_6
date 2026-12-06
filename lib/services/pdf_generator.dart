import 'dart:io';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'template_service.dart';
import '../models/beneficiaire.dart';
import '../models/annexe_request.dart';
import '../models/annexe_logic.dart';

/// محرك تحرير مدفوع بالكامل بملفات JSON.
///
/// الفكرة: كل حقل داخل assets/data/*.json (interactive_fields) يُعامل كـ "متغير"
/// اسمه هو pdf_field_name الموجود في الملف نفسه. قيم هذه المتغيرات تُستورد
/// أثناء الحجز من الواجهة أو من قاعدة البيانات عبر Map<String,String>.
/// لا توجد أي إحداثيات أو نصوص مكتوبة يدوياً هنا — كل شيء يأتي من JSON.
class PdfGenerator {
  static const double mmToPt = 2.83465;
  static double m(double mm) => mm * mmToPt;

  static String _formatDate(DateTime? date) =>
      date != null ? DateFormat('dd/MM/yyyy').format(date) : '';

  static Future<pw.Font> _loadFont() async {
    final fontData = await rootBundle.load("assets/fonts/times.ttf");
    return pw.Font.ttf(fontData);
  }

  // ------------------------------------------------------------------
  // 1) رسم الخلفية الثابتة (الجداول والخطوط والعناوين المطبوعة) من JSON
  // ------------------------------------------------------------------
  static List<pw.Widget> _buildBackground(AnnexeTemplate tpl, pw.Font font) {
    final List<pw.Widget> widgets = [];

    // 1.أ الخطوط والمستطيلات (vector_layout)
    for (final item in tpl.vectorLayout) {
      if (item is! Map) continue;
      final type = (item['type'] ?? '').toString();

      if (type == 'rectangle' && item['rect_mm'] != null) {
        final r = item['rect_mm'];
        final w = ((r['width'] ?? 0) as num).toDouble();
        final h = ((r['height'] ?? 0) as num).toDouble();
        final x = ((r['x'] ?? 0) as num).toDouble();
        final y = ((r['y'] ?? 0) as num).toDouble();

        widgets.add(
          pw.Positioned(
            left: m(x), top: m(y),
            child: pw.Container(
              width: m(w), height: m(h),
              decoration: pw.BoxDecoration(
                color: (w > 5 || h > 5) ? null : PdfColors.black,
                border: (w > 5 || h > 5) ? pw.Border.all(width: 0.5) : null,
              ),
            ),
          ),
        );
      } else if (type == 'line' && item['from_mm'] != null) {
        final start = item['from_mm'] as List;
        final end = item['to_mm'] as List;
        if (start.length < 2 || end.length < 2) continue;

        final x1 = (start[0] as num).toDouble();
        final y1 = (start[1] as num).toDouble();
        final x2 = (end[0] as num).toDouble();
        final y2 = (end[1] as num).toDouble();

        final w = (x2 - x1).abs();
        final h = (y2 - y1).abs();

        // تخطي علامات ✓ القديمة (خطوط قطرية) فوق مربعات الاختيار —
        // رسومها كمستطيل مملوء يظهر كمربع أسود يكسر شكل المستند
        final isDiagonal = w > 0.5 && h > 0.5;
        if (isDiagonal) {
          final bx = (x1 < x2 ? x1 : x2), by = (y1 < y2 ? y1 : y2);
          final hitsCheckbox = tpl.checkBoxFields.any((cb) =>
              bx < cb.x + cb.w && bx + w > cb.x &&
              by < cb.y + cb.h && by + h > cb.y);
          if (hitsCheckbox) continue;
        }

        widgets.add(
          pw.Positioned(
            left: m(x1 < x2 ? x1 : x2), top: m(y1 < y2 ? y1 : y2),
            child: pw.Container(
              width: m(w == 0 ? 0.3 : w),
              height: m(h == 0 ? 0.3 : h),
              color: PdfColors.black,
            ),
          ),
        );
      }
    }

    // 1.ب النصوص الثابتة (العناوين) — مع حماية من الحقول الناقصة
    // وإزالة التكرار: بعض ملفات JSON تحتوي طبقتين نصيتين متطابقتين
    final List<pw.Widget> textWidgets = [];
    final List<Map<String, double>> placedBoxes = [];

    for (final item in tpl.staticTextSpans) {
      if (item is! Map) continue;
      final text = (item['text'] ?? '').toString();
      final bbox = item['bbox_mm'];
      if (text.trim().isEmpty || bbox is! List || bbox.length < 2) continue;

      final fontType = (item['font'] ?? '').toString();

      // بيانات المستفيد القديمة المحفورة في PDF المصدر لا تُطبع (هي الآن متغيرات)
      if (fontType.contains('ChromeSansMM') ||
          fontType.contains('TimesNewRoman,Bold')) {
        continue;
      }

      final fontSize = ((item['font_size_pt'] ?? 10) as num).toDouble();
      final isBold = fontType.contains('Bold');
      final x = (bbox[0] as num).toDouble();
      final y = (bbox[1] as num).toDouble();

      // إزالة التكرار: تخطّي النص الذي يتداخل هندسياً مع نص مطبوع سابقاً
      final double x1 = bbox.length > 2
          ? (bbox[2] as num).toDouble() : x + text.length * fontSize * 0.5;
      final double y1 = bbox.length > 3
          ? (bbox[3] as num).toDouble() : y + fontSize;
      bool duplicate = false;
      for (final b in placedBoxes) {
        if (x < b['x1']! && b['x0']! < x1 && y < b['y1']! && b['y0']! < y1) {
          duplicate = true; break;
        }
      }
      if (duplicate) continue;
      placedBoxes.add({'x0': x, 'y0': y, 'x1': x1, 'y1': y1});

      widgets.add(
        pw.Positioned(
          left: m(x), top: m(y),
          child: pw.Text(
            text,
            style: pw.TextStyle(
              font: font, fontSize: fontSize,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ),
      );
    }
    return widgets;
  }

  // ------------------------------------------------------------------
  // 2) حقن قيم المتغيرات في مواضعها بدلالة اسم الحقل في JSON
  //    الحقول المكررة (Commune مثلاً في مواضع عدة) تُملأ كلها تلقائياً.
  // ------------------------------------------------------------------
  static List<pw.Widget> _buildDynamicValues(
    AnnexeTemplate tpl, pw.Font font, Map<String, String> values,
  ) {
    final List<pw.Widget> widgets = [];

    for (final field in tpl.fields) {
      if (field.isCheckBox) continue; // مربعات الاختيار تُعالج عبر الشطر
      final value = values[field.name];
      if (value == null || value.trim().isEmpty) continue;

      widgets.add(
        pw.Positioned(
          left: m(field.x), top: m(field.y),
          child: pw.Container(
            width: m(field.w), height: m(field.h),
            alignment: pw.Alignment.centerLeft,
            child: pw.Text(
              value,
              style: pw.TextStyle(
                font: font,
                fontSize: _fitFontSize(value, field.w, field.h),
                fontWeight: pw.FontWeight.bold,
              ),
              maxLines: 2,
              overflow: pw.TextOverflow.visible,
            ),
          ),
        ),
      );
    }
    return widgets;
  }

  /// حجم خط تلقائي: يُصغَّر النص الطويل ليبقى داخل حدود الحقل المرسومة في JSON
  /// بدل أن يفيض ويكسر شكل المستند.
  static double _fitFontSize(String text, double wMm, double hMm) {
    final double boxPt = m(wMm);
    final double byHeight = m(hMm) * 0.85;
    final double byWidth = text.length > 0 ? boxPt / (text.length * 0.52) : 10.0;
    double size = byWidth < byHeight ? byWidth : byHeight;
    if (size > 10.5) size = 10.5;
    if (size < 4.0) size = 4.0;
    return size;
  }

  // ------------------------------------------------------------------
  // 3) مربعات الاختيار تُقرأ من JSON باسمها — لا إحداثيات مكتوبة يدوياً
  // ------------------------------------------------------------------
  static pw.Widget _buildCheckBoxFromTemplate(
    AnnexeTemplate tpl, String fieldName, bool isChecked,
  ) {
    JsonField? box;
    for (final f in tpl.checkBoxFields) {
      if (f.name == fieldName) { box = f; break; }
    }
    // أمان: لو الاسم غير موجود في JSON لا نرسم شيئاً بدل أن نقع في خطأ
    if (box == null) return const pw.SizedBox();

    return pw.Positioned(
      left: m(box.x), top: m(box.y),
      child: pw.Container(
        width: m(box.w), height: m(box.h),
        alignment: pw.Alignment.center,
        child: isChecked
            ? pw.Text('X', style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold))
            : const pw.SizedBox(),
      ),
    );
  }

  // ------------------------------------------------------------------
  // 4) توليد الملحق 05 — القيم تأتي من الحجز (الواجهة + قاعدة البيانات)
  // ------------------------------------------------------------------
  static Future<pw.Document> generateAnnexe05({
    required Beneficiaire b,
    required String montantChiffre,
    required String montantLettre,
    required bool isT1, required bool isT2,
    required DateTime? dateDemande, required String commune,
  }) async {
    final pdf = pw.Document();
    final font = await _loadFont();
    final tpl = await AnnexeTemplate.load('assets/data/Annexe_05_fields.json');

    // خريطة المتغيرات: المفتاح = pdf_field_name داخل JSON بالضبط
    final Map<String, String> values = {
      'Code_beneficiare': b.code,
      'nom_prenom_prenom_pere_benificiare': b.nomPrenom,
      'adresse_beneficiare': b.adresse,
      'Dernier_cinq_chiffre_code_beneficiare': b.last5,
      'date_decision': _formatDate(b.dateDecision),
      'date_demande': _formatDate(dateDemande),
      'Commune': commune,
      'Montant_en_chiffre': montantChiffre,
      'MONTANT_EN_LETTRE': montantLettre,
      'Numero_ccp': b.numeroCcp,
    };

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4, margin: pw.EdgeInsets.zero,
        build: (pw.Context context) {
          return pw.Stack(
            fit: pw.StackFit.expand,
            children: [
              ..._buildBackground(tpl, font),
              ..._buildDynamicValues(tpl, font, values),
              _buildCheckBoxFromTemplate(tpl, 'Premiere_TRANCHE', isT1),
              _buildCheckBoxFromTemplate(tpl, 'Deuxième_TRANCHE', isT2),
            ],
          );
        },
      ),
    );
    return pdf;
  }

  // ------------------------------------------------------------------
  // 5) توليد الملحق 06
  // ------------------------------------------------------------------
  static Future<pw.Document> generateAnnexe06({
    required AnnexeRequest req, required AnnexeLogic logic,
    required String wilaya, required String daira, required String commune,
  }) async {
    final pdf = pw.Document();
    final font = await _loadFont();
    final b = req.beneficiaire;
    final tpl = await AnnexeTemplate.load('assets/data/Annexe_06_fields.json');

    final Map<String, String> values = {
      'Wilaya': wilaya,
      'Daira': daira,
      'Commune': commune,
      'Nom_subdivisionnaire': req.subdivisionnaire,
      'nom_prenom_prenom_pere_benificiare': b.nomPrenom,
      'adresse_beneficiare': b.adresse,
      'Dernier_cinq_chiffre_code_beneficiare': b.last5,
      'date_decision': _formatDate(b.dateDecision),
      'Date_visite': _formatDate(req.dateVisite),
      'date_elaboration_de_pv': _formatDate(req.datePV),
      'Numero_permis_de_construire': req.numeroPermis,
      'Date_permis_de_construire': _formatDate(req.datePermis),
      'Type_de_travaux_1_tranche': logic.rubrique1,
      'Type_de_travaux_2_tranche': logic.rubrique2,
      'Pourcentage_de_travaux_1_tranche_en_chiffre': logic.pct1Num,
      'Pourcentage_de_travaux_2_tranche_en_chiffre': logic.pct2Num,
      'Pourcentage_de_travaux_1_tranche_en_lettre': logic.pct1Txt,
      'Pourcentage_de_travaux_2_tranche_en_lettre': logic.pct2Txt,
      'Observation_1_tranche': req.observation1,
      'Observation_2_tranche': req.observation2,
      'Observation_complimentaire': req.observationComp,
    };

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4, margin: pw.EdgeInsets.zero,
        build: (pw.Context context) {
          return pw.Stack(
            fit: pw.StackFit.expand,
            children: [
              ..._buildBackground(tpl, font),
              ..._buildDynamicValues(tpl, font, values),
              _buildCheckBoxFromTemplate(tpl, 'Premiere_tranche', logic.isT1),
              _buildCheckBoxFromTemplate(tpl, 'Deuxième_tranche', logic.isT2),
            ],
          );
        },
      ),
    );
    return pdf;
  }
}
