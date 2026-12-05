import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import '../models/beneficiaire.dart';
import '../models/annexe_request.dart';
import '../models/annexe_logic.dart';

class PdfGenerator {
  static const double mmToPt = 2.83465;
  static double m(double mm) => mm * mmToPt;

  static String _formatDate(DateTime? date) => date != null ? DateFormat('dd/MM/yyyy').format(date) : '';

  static Future<pw.Font> _loadFont() async {
    try {
      final fontData = await rootBundle.load("assets/fonts/times.ttf");
      return pw.Font.ttf(fontData);
    } catch (e) {
      return pw.Font.times(); 
    }
  }

  // دالة لرسم الخلفية الثابتة (الخطوط والنصوص المطبوعة)
  static Future<List<pw.Widget>> _buildBackground(String jsonPath, pw.Font font) async {
    final String jsonString = await rootBundle.loadString(jsonPath);
    final Map<String, dynamic> data = jsonDecode(jsonString);
    final List<pw.Widget> widgets = [];

    // 1. الخطوط والمستطيلات
    if (data['vector_layout'] != null) {
      for (var item in data['vector_layout']) {
        if (item['type'] == 'rectangle' && item['rect_mm'] != null) {
          final r = item['rect_mm'];
          final w = (r['width'] as num).toDouble();
          final h = (r['height'] as num).toDouble();
          final x = (r['x'] as num).toDouble();
          final y = (r['y'] as num).toDouble();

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
            )
          );
        } else if (item['type'] == 'line' && item['from_mm'] != null) {
          final start = item['from_mm'];
          final end = item['to_mm'];
          final x1 = (start[0] as num).toDouble();
          final y1 = (start[1] as num).toDouble();
          final x2 = (end[0] as num).toDouble();
          final y2 = (end[1] as num).toDouble();

          final w = (x2 - x1).abs();
          final h = (y2 - y1).abs();

          widgets.add(
            pw.Positioned(
              left: m(x1 < x2 ? x1 : x2), top: m(y1 < y2 ? y1 : y2),
              child: pw.Container(
                width: m(w == 0 ? 0.3 : w),
                height: m(h == 0 ? 0.3 : h),
                color: PdfColors.black,
              ),
            )
          );
        }
      }
    }

    // 2. النصوص الثابتة (العناوين)
    if (data['static_text_spans'] != null) {
      for (var item in data['static_text_spans']) {
        final text = item['text'] ?? '';
        final fontType = (item['font'] ?? '').toString();

        // تجاهل النصوص التي كانت بيانات مستفيد سابق
        if (fontType.contains('ChromeSansMM') || fontType.contains('TimesNewRoman,Bold')) {
          continue;
        }

        final bbox = item['bbox_mm'];
        final fontSize = (item['font_size_pt'] as num?)?.toDouble() ?? 10.0;
        final isBold = fontType.contains('Bold');
        
        final x = (bbox[0] as num).toDouble();
        final y = (bbox[1] as num).toDouble();

        if (text.toString().trim().isEmpty) continue;

        widgets.add(
          pw.Positioned(
            left: m(x), top: m(y),
            child: pw.Text(
              text.toString(),
              style: pw.TextStyle(
                font: font, fontSize: fontSize,
                fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          )
        );
      }
    }
    return widgets;
  }

  // دالة عبقرية: تبحث عن الحقل بالاسم وتضع النص في المنتصف تماماً بناءً على rect_mm
  static Future<List<pw.Widget>> _buildDynamicFields(
    String jsonPath, pw.Font font, Map<String, String> fieldValues
  ) async {
    final String jsonString = await rootBundle.loadString(jsonPath);
    final Map<String, dynamic> data = jsonDecode(jsonString);
    final List<pw.Widget> widgets = [];

    if (data['interactive_fields'] != null) {
      for (var field in data['interactive_fields']) {
        final fieldName = field['pdf_field_name'];
        if (fieldName == null || !fieldValues.containsKey(fieldName)) continue;

        final value = fieldValues[fieldName];
        if (value == null || value.trim().isEmpty) continue;

        final r = field['rect_mm'];
        final x = (r['x'] as num).toDouble();
        final y = (r['y'] as num).toDouble();
        final w = (r['width'] as num).toDouble();
        final h = (r['height'] as num).toDouble();

        widgets.add(
          pw.Positioned(
            left: m(x), top: m(y),
            child: pw.Container(
              width: m(w), height: m(h),
              alignment: pw.Alignment.centerLeft, // محاذاة لليسار
              child: pw.Text(
                value,
                style: pw.TextStyle(font: font, fontSize: 11, fontWeight: pw.FontWeight.bold),
                maxLines: 2, overflow: pw.TextOverflow.visible,
              ),
            ),
          )
        );
      }
    }
    return widgets;
  }

  static Future<pw.Document> generateAnnexe05({
    required Beneficiaire b, required String montantChiffre, required String montantLettre,
    required bool isT1, required bool isT2, required DateTime? dateDemande, required String commune,
  }) async {
    final pdf = pw.Document();
    final font = await _loadFont();
    final bgWidgets = await _buildBackground('assets/data/Annexe_05_fields.json', font);

    // تجهيز البيانات التي نريد حقنها
    final dynamicValues = {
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

    final dataWidgets = await _buildDynamicFields('assets/data/Annexe_05_fields.json', font, dynamicValues);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4, margin: pw.EdgeInsets.zero,
        build: (pw.Context context) {
          return pw.Stack(
            fit: pw.StackFit.expand,
            children: [
              ...bgWidgets,
              ...dataWidgets, // حقن البيانات هنا
              _buildCheckBox(isT1, 119.2, 109.0),
              _buildCheckBox(isT2, 148.8, 109.0),
            ],
          );
        },
      ),
    );
    return pdf;
  }

  static Future<pw.Document> generateAnnexe06({
    required AnnexeRequest req, required AnnexeLogic logic,
    required String wilaya, required String daira, required String commune,
  }) async {
    final pdf = pw.Document();
    final font = await _loadFont();
    final b = req.beneficiaire;
    final bgWidgets = await _buildBackground('assets/data/Annexe_06_fields.json', font);

    final dynamicValues = {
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

    final dataWidgets = await _buildDynamicFields('assets/data/Annexe_06_fields.json', font, dynamicValues);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4, margin: pw.EdgeInsets.zero,
        build: (pw.Context context) {
          return pw.Stack(
            fit: pw.StackFit.expand,
            children: [
              ...bgWidgets,
              ...dataWidgets, // حقن البيانات هنا
              _buildCheckBox(logic.isT1, 54.3, 148.5),
              _buildCheckBox(logic.isT2, 144.5, 148.2),
            ],
          );
        },
      ),
    );
    return pdf;
  }

  static pw.Widget _buildCheckBox(bool isChecked, double xMm, double yMm) {
    return pw.Positioned(
      left: m(xMm), top: m(yMm),
      child: pw.Container(
        width: m(5), height: m(5),
        decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.8)),
        child: isChecked ? pw.Center(child: pw.Text('X', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold))) : pw.SizedBox(),
      ),
    );
  }
}
