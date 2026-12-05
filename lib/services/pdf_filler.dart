import 'package:flutter/services.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:intl/intl.dart';
import '../models/beneficiaire.dart';
import '../models/annexe_request.dart';
import '../models/annexe_logic.dart';

class PdfFiller {
  static String _formatDate(DateTime? date) => date != null ? DateFormat('dd/MM/yyyy').format(date) : '';

  // دالة تعبئة كل الحقول النصية التي تحمل نفس الاسم
  static void _setAllText(PdfForm form, String name, String value) {
    for (int i = 0; i < form.fields.count; i++) {
      final field = form.fields[i];
      if (field != null && field.name == name && field is PdfTextBoxField) {
        field.text = value;
      }
    }
  }

  // دالة تعبئة كل القوائم المنسدلة التي تحمل نفس الاسم
  static void _setAllCombo(PdfForm form, String name, String value) {
    for (int i = 0; i < form.fields.count; i++) {
      final field = form.fields[i];
      if (field != null && field.name == name && field is PdfComboBoxField) {
        field.selectedValue = value;
        field.text = value; 
      }
    }
  }

  // دالة تعبئة كل مربعات الاختيار التي تحمل نفس الاسم
  static void _setAllCheck(PdfForm form, String name, bool isChecked) {
    for (int i = 0; i < form.fields.count; i++) {
      final field = form.fields[i];
      if (field != null && field.name == name && field is PdfCheckBoxField) {
        field.isChecked = isChecked;
      }
    }
  }

  static Future<List<int>> fillAnnexe05({
    required Beneficiaire b,
    required String montantChiffre,
    required String montantLettre,
    required bool isT1,
    required bool isT2,
    required DateTime dateDemande,
  }) async {
    final ByteData data = await rootBundle.load('assets/templates/Annexe_05_Officiel.pdf');
    final PdfDocument document = PdfDocument(inputBytes: data.buffer.asUint8List());
    final PdfForm form = document.form;

    // 1. البيانات النصية (سيتم ملء كل الحقول حتى لو تكرر الاسم)
    _setAllText(form, 'Code_beneficiare', b.code);
    _setAllText(form, 'nom_prenom_prenom_pere_benificiare', b.nomPrenom);
    _setAllText(form, 'adresse_beneficiare', b.adresse); // تتكرر مرتين في PDF
    _setAllText(form, 'Dernier_cinq_chiffre_code_beneficiare', b.last5);
    _setAllText(form, 'date_decision', _formatDate(b.dateDecision));
    _setAllText(form, 'Numero_ccp', b.numeroCcp);
    _setAllText(form, 'date_demande', _formatDate(dateDemande)); 
    _setAllText(form, 'Commune', "DEUX BASSINS"); // تتكرر 3 مرات

    // 2. المبالغ (ComboBox)
    _setAllCombo(form, 'Montant_en_chiffre', montantChiffre);
    _setAllCombo(form, 'MONTANT_EN_LETTRE', montantLettre);

    // 3. الأشطر (CheckBox)
    _setAllCheck(form, 'Premiere_TRANCHE', isT1);
    _setAllCheck(form, 'Deuxième_TRANCHE', isT2);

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

    // 1. البيانات النصية
    _setAllText(form, 'Wilaya', wilaya);
    _setAllText(form, 'Daira', daira); // تتكرر مرتين
    _setAllText(form, 'Commune', commune); // تتكرر 3 مرات
    _setAllText(form, 'Nom_subdivisionnaire', req.subdivisionnaire);
    _setAllText(form, 'nom_prenom_prenom_pere_benificiare', b.nomPrenom);
    _setAllText(form, 'adresse_beneficiare', b.adresse);
    _setAllText(form, 'Dernier_cinq_chiffre_code_beneficiare', b.last5);
    _setAllText(form, 'date_decision', _formatDate(b.dateDecision));
    _setAllText(form, 'Date_visite', _formatDate(req.dateVisite));
    _setAllText(form, 'Numero_permis_de_construire', req.numeroPermis);
    _setAllText(form, 'Date_permis_de_construire', _formatDate(req.datePermis));
    
    _setAllText(form, 'Type_de_travaux_1_tranche', logic.rubrique1);
    _setAllText(form, 'Type_de_travaux_2_tranche', logic.rubrique2);
    _setAllText(form, 'Pourcentage_de_travaux_1_tranche_en_chiffre', logic.pct1Num);
    _setAllText(form, 'Pourcentage_de_travaux_2_tranche_en_chiffre', logic.pct2Num);
    _setAllText(form, 'Pourcentage_de_travaux_1_tranche_en_lettre', logic.pct1Txt);
    _setAllText(form, 'Pourcentage_de_travaux_2_tranche_en_lettre', logic.pct2Txt);
    
    _setAllText(form, 'Observation_1_tranche', req.observation1);
    _setAllText(form, 'Observation_2_tranche', req.observation2);
    _setAllText(form, 'Observation_complimentaire', req.observationComp);
    
    // 2. الأشطر (CheckBox)
    _setAllCheck(form, 'Premiere_tranche', logic.isT1);
    _setAllCheck(form, 'Deuxième_tranche', logic.isT2);

    final bytes = await document.save();
    document.dispose();
    return bytes;
  }
}
