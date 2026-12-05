import 'package:flutter/services.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:intl/intl.dart';
import '../models/beneficiaire.dart';
import '../models/annexe_request.dart';
import '../models/annexe_logic.dart';

class PdfFiller {
  static String _formatDate(DateTime? date) => date != null ? DateFormat('dd/MM/yyyy').format(date) : '';

  // دالة عبقرية تمر على كل الحقول وتملأها بذكاء
  static void _fillForm(PdfForm form, Map<String, String> values) {
    for (int i = 0; i < form.fields.count; i++) {
      final field = form.fields[i];
      if (field == null || field.name == null) continue;

      final name = field.name!.trim();
      
      // البحث عن القيمة المطابقة (تطابق تام أو يبدأ بالاسم متبوعاً بشرطة سفلية)
      String? valueToSet;
      for (final key in values.keys) {
        if (name == key || name.startsWith('${key}_')) {
          valueToSet = values[key];
          break;
        }
      }

      if (valueToSet == null) continue;

      // 1. تعبئة الحقول النصية
      if (field is PdfTextBoxField) {
        field.text = valueToSet;
      } 
      // 2. تعبئة القوائم المنسدلة (بحماية من الانهيار)
      else if (field is PdfComboBoxField) {
        try {
          bool found = false;
          // محاولة البحث عن العنصر في القائمة واختياره بالرقم (أكثر أماناً)
          for (int j = 0; j < field.items.count; j++) {
            if (field.items[j].text == valueToSet || field.items[j].value == valueToSet) {
              field.selectedIndex = j;
              found = true;
              break;
            }
          }
          // إذا لم يجده، يحاول إدخال النص مباشرة (قد يفشل في بعض الملفات التالفة)
          if (!found) {
            field.selectedValue = valueToSet; 
          }
        } catch (e) {
          // إذا حدث خطأ في الملف، نتجاهله لكي لا يتوقف التطبيق
          print('تخطي خطأ في الحقل $name: $e');
        }
      } 
      // 3. تعبئة مربعات الاختيار
      else if (field is PdfCheckBoxField) {
        field.isChecked = (valueToSet == 'true');
      }
    }
  }

  static Future<List<int>> fillAnnexe05({
    required Beneficiaire b,
    required String montantChiffre,
    required String montantLettre,
    required bool isT1,
    required bool isT2,
    required DateTime? dateDemande,
  }) async {
    final ByteData data = await rootBundle.load('assets/templates/Annexe_05_Officiel.pdf');
    final PdfDocument document = PdfDocument(inputBytes: data.buffer.asUint8List());
    final PdfForm form = document.form;

    final values = {
      'Code_beneficiare': b.code,
      'nom_prenom_prenom_pere_benificiare': b.nomPrenom,
      'adresse_beneficiare': b.adresse,
      'Dernier_cinq_chiffre_code_beneficiare': b.last5,
      'date_decision': _formatDate(b.dateDecision),
      'Numero_ccp': b.numeroCcp,
      'date_demande': _formatDate(dateDemande),
      'Commune': "DEUX BASSINS", // سيتم ملء Commune و Commune_01 و Commune_02
      'Montant_en_chiffre': montantChiffre,
      'MONTANT_EN_LETTRE': montantLettre,
      'Premiere_TRANCHE': isT1.toString(),
      'Deuxième_TRANCHE': isT2.toString(),
    };

    _fillForm(form, values);

    final bytes = await document.save();
    document.dispose();
    return bytes;
  }

  static Future<List<int>> fillAnnexe06({
    required AnnexeRequest req,
    required AnnexeLogic logic,
    required String wilaya,
    required String daira,
    required String commune,
  }) async {
    final ByteData data = await rootBundle.load('assets/templates/Annexe_06_Officiel.pdf');
    final PdfDocument document = PdfDocument(inputBytes: data.buffer.asUint8List());
    final PdfForm form = document.form;
    final b = req.beneficiaire;

    final values = {
      'Wilaya': wilaya,
      'Daira': daira,       // سيملأ Daira و Daira_01 و Daira_02
      'Commune': commune,   // سيملأ Commune و Commune_01 و Commune_02 و Commune_03
      'Nom_subdivisionnaire': req.subdivisionnaire,
      'nom_prenom_prenom_pere_benificiare': b.nomPrenom,
      'adresse_beneficiare': b.adresse,
      'Dernier_cinq_chiffre_code_beneficiare': b.last5,
      'date_decision': _formatDate(b.dateDecision),
      'Date_visite': _formatDate(req.dateVisite),
      'date_elaboration_de_pv': _formatDate(req.datePV),
      'DATE_redaction': _formatDate(req.datePV),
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
      'Premiere_tranche': logic.isT1.toString(),
      'Deuxième_tranche': logic.isT2.toString(),
    };

    _fillForm(form, values);

    final bytes = await document.save();
    document.dispose();
    return bytes;
  }
}
