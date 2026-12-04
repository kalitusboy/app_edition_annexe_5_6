import 'package:flutter/services.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:intl/intl.dart';
import '../models/beneficiaire.dart';
import '../models/annexe_request.dart';
import '../models/annexe_logic.dart';

class PdfFiller {
  static String _formatDate(DateTime? date) {
    return date != null ? DateFormat('dd/MM/yyyy').format(date) : '';
  }

  // دالة مساعدة للبحث عن الحقل بالاسم
  static PdfField? _getField(PdfForm form, String name) {
    for (int i = 0; i < form.fields.count; i++) {
      if (form.fields[i]!.name == name) {
        return form.fields[i];
      }
    }
    return null;
  }

  static Future<List<int>> fillAnnexe05({
    required Beneficiaire b,
    required String montantChiffre,
    required String montantLettre,
    required bool isT1,
    required bool isT2,
  }) async {
    final ByteData data = await rootBundle.load('assets/templates/Annexe_05_Officiel.pdf');
    final PdfDocument document = PdfDocument(inputBytes: data.buffer.asUint8List());
    final PdfForm form = document.form;

    void setText(String name, String value) {
      final field = _getField(form, name);
      if (field != null && field is PdfTextBoxField) {
        field.text = value;
      }
    }

    void setCheckBox(String name, bool isChecked) {
      final field = _getField(form, name);
      if (field != null && field is PdfCheckBoxField) {
        field.isChecked = isChecked;
      }
    }

    setText('Code_beneficiare', b.code);
    setText('nom_prenom_prenom_pere_benificiare', b.nomPrenom);
    setText('adresse_beneficiare', b.adresse);
    setText('Dernier_cinq_chiffre_code_beneficiare', b.last5);
    setText('date_decision', _formatDate(b.dateDecision));
    setText('Numero_ccp', b.numeroCcp);
    setText('Montant_en_chiffre', montantChiffre);
    setText('MONTANT_EN_LETTRE', montantLettre);
    
    setCheckBox('Premiere_TRANCHE', isT1);
    setCheckBox('Deuxième_TRANCHE', isT2);

    final List<int> bytes = await document.save();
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

    void setText(String name, String value) {
      final field = _getField(form, name);
      if (field != null && field is PdfTextBoxField) {
        field.text = value;
      }
    }

    void setCheckBox(String name, bool isChecked) {
      final field = _getField(form, name);
      if (field != null && field is PdfCheckBoxField) {
        field.isChecked = isChecked;
      }
    }

    final b = req.beneficiaire;

    setText('Wilaya', wilaya);
    setText('Daira', daira);
    setText('Commune', commune);
    setText('Nom_subdivisionnaire', req.subdivisionnaire);
    setText('nom_prenom_prenom_pere_benificiare', b.nomPrenom);
    setText('adresse_beneficiare', b.adresse);
    setText('Dernier_cinq_chiffre_code_beneficiare', b.last5);
    setText('date_decision', _formatDate(b.dateDecision));
    setText('Date_visite', _formatDate(req.dateVisite));
    setText('date_elaboration_de_pv', _formatDate(req.datePV));
    setText('Numero_permis_de_construire', req.numeroPermis);
    setText('Date_permis_de_construire', _formatDate(req.datePermis));
    
    setText('Type_de_travaux_1_tranche', logic.rubrique1);
    setText('Type_de_travaux_2_tranche', logic.rubrique2);
    setText('Pourcentage_de_travaux_1_tranche_en_chiffre', logic.pct1Num);
    setText('Pourcentage_de_travaux_2_tranche_en_chiffre', logic.pct2Num);
    setText('Pourcentage_de_travaux_1_tranche_en_lettre', logic.pct1Txt);
    setText('Pourcentage_de_travaux_2_tranche_en_lettre', logic.pct2Txt);
    
    setText('Observation_1_tranche', req.observation1);
    setText('Observation_2_tranche', req.observation2);
    setText('Observation_complimentaire', req.observationComp);
    
    setCheckBox('Premiere_tranche', logic.isT1);
    setCheckBox('Deuxième_tranche', logic.isT2);

    final List<int> bytes = await document.save();
    document.dispose();
    return bytes;
  }
}
