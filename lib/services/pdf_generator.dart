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

  // دالة لتحميل الخط مع توفير خط بديل في حال فشل التحميل
  static Future<pw.Font> _loadFont() async {
    try {
      final fontData = await rootBundle.load("assets/fonts/times.ttf");
      return pw.Font.ttf(fontData);
    } catch (e) {
      print("⚠️ لم يتم العثور على الخط times.ttf، سيتم استخدام الخط الافتراضي.");
      return pw.Font.times(); // خط بديل مدمج في المكتبة
    }
  }

  static Future<List<pw.Widget>> _buildBackground(String jsonPath, pw.Font font) async {
    final String jsonString = await rootBundle.loadString(jsonPath);
    final Map<String, dynamic> data = jsonDecode(jsonString);
    final List<pw.Widget> widgets = [];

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

    if (data['static_text_spans'] != null) {
      for (var item in data['static_text_spans']) {
        final bbox = item['bbox_mm'];
        final text = item['text'] ?? '';
        final fontSize = (item['font_size_pt'] as num?)?.toDouble() ?? 10.0;
        final isBold = (item['font'] ?? '').toString().contains('Bold');
        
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

  static pw.Widget _buildData(String text, double xMm, double yMm, double fontSize, pw.Font font, {bool isBold = false, double? widthMm}) {
    if (text.trim().isEmpty) return pw.SizedBox();
    return pw.Positioned(
      left: m(xMm), top: m(yMm),
      child: pw.Container(
        width: widthMm != null ? m(widthMm) : null,
        child: pw.Text(
          text,
          style: pw.TextStyle(font: font, fontSize: fontSize, fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal),
          maxLines: 3, overflow: pw.TextOverflow.visible,
        ),
      ),
    );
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

  static Future<pw.Document> generateAnnexe05({
    required Beneficiaire b, required String montantChiffre, required String montantLettre,
    required bool isT1, required bool isT2, required DateTime? dateDemande, required String commune,
  }) async {
    final pdf = pw.Document();
    final font = await _loadFont();
    final bgWidgets = await _buildBackground('assets/data/Annexe_05_fields.json', font);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4, margin: pw.EdgeInsets.zero,
        build: (pw.Context context) {
          return pw.Stack(
            fit: pw.StackFit.expand, // <--- إجبار الـ Stack على التمدد
            children: [
              ...bgWidgets,
              _buildData(b.code, 43.5, 23.6, 14, font, isBold: true, widthMm: 150),
              _buildData(b.nomPrenom, 39.2, 44.1, 12, font, widthMm: 120),
              _buildData(b.adresse, 54.1, 53.9, 12, font, widthMm: 60),
              _buildData(b.last5, 17.3, 68.9, 12, font),
              _buildData(_formatDate(b.dateDecision), 50.5, 68.9, 12, font),
              _buildData(commune, 121.6, 54.6, 12, font),
              _buildData(commune, 156.2, 96.9, 12, font),
              _buildData(commune, 122.6, 214.0, 12, font),
              _buildData(montantChiffre, 101.7, 117.5, 12, font, isBold: true),
              _buildData(montantLettre, 39.7, 128.0, 11, font, widthMm: 120),
              _buildData(b.numeroCcp, 107.5, 139.7, 12, font),
              _buildData(_formatDate(dateDemande), 159.1, 214.0, 12, font),
              _buildCheckBox(isT1, 119.2, 109.0),
              _buildCheckBox(isT2, 148.8, 109.0),
              
              // نص تجريبي للتأكد من أن الصفحة ليست فارغة
              pw.Positioned(
                left: m(10), top: m(280),
                child: pw.Text("SI VOUS VOYEZ CE TEXTE, LE PDF FONCTIONNE", style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.red)),
              )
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

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4, margin: pw.EdgeInsets.zero,
        build: (pw.Context context) {
          return pw.Stack(
            fit: pw.StackFit.expand, // <--- إجبار الـ Stack على التمدد
            children: [
              ...bgWidgets,
              _buildData(wilaya, 165.8, 27.3, 10, font, widthMm: 40),
              _buildData(daira, 38.1, 33.1, 10, font, widthMm: 55),
              _buildData(daira, 47.9, 44.6, 10, font, widthMm: 50),
              _buildData(commune, 161.3, 33.4, 10, font, widthMm: 40),
              _buildData(commune, 145.5, 57.0, 10, font, widthMm: 35),
              _buildData(commune, 169.3, 70.8, 10, font, widthMm: 40),
              _buildData(commune, 129.8, 175.8, 10, font, widthMm: 35),
              _buildData(req.subdivisionnaire, 42.6, 38.0, 10, font, widthMm: 30),
              _buildData(_formatDate(req.dateVisite), 81.5, 50.2, 10, font),
              _buildData(b.adresse, 97.9, 57.5, 10, font, widthMm: 35),
              _buildData(b.nomPrenom, 57.3, 60.8, 10, font, widthMm: 60),
              _buildData(b.last5, 179.1, 61.7, 10, font),
              _buildData(_formatDate(b.dateDecision), 21.9, 66.0, 10, font),
              _buildData(req.numeroPermis, 68.4, 70.6, 10, font),
              _buildData(_formatDate(req.datePermis), 92.2, 71.2, 10, font),
              _buildData(logic.rubrique1, 60.9, 83.3, 9, font, widthMm: 60),
              _buildData(logic.pct1Num, 59.7, 92.2, 9, font),
              _buildData(logic.pct1Txt, 59.9, 99.6, 9, font),
              _buildData(req.observation1, 59.5, 107.9, 9, font, widthMm: 60),
              _buildData(logic.rubrique2, 126.9, 83.9, 9, font, widthMm: 60),
              _buildData(logic.pct2Num, 127.3, 92.2, 9, font),
              _buildData(logic.pct2Txt, 128.0, 99.8, 9, font),
              _buildData(req.observation2, 128.5, 108.4, 9, font, widthMm: 60),
              _buildData(req.observationComp, 13.2, 163.3, 10, font, widthMm: 180),
              _buildData(_formatDate(req.datePV), 171.7, 175.0, 10, font),
              _buildCheckBox(logic.isT1, 54.3, 148.5),
              _buildCheckBox(logic.isT2, 144.5, 148.2),

              // نص تجريبي للتأكد من أن الصفحة ليست فارغة
              pw.Positioned(
                left: m(10), top: m(280),
                child: pw.Text("SI VOUS VOYEZ CE TEXTE, LE PDF FONCTIONNE", style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.red)),
              )
            ],
          );
        },
      ),
    );
    return pdf;
  }
}
