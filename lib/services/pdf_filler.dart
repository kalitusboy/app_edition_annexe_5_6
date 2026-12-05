import 'package:flutter/services.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:intl/intl.dart';
import '../models/beneficiaire.dart';
import '../models/annexe_request.dart';
import '../models/annexe_logic.dart';

class PdfFiller {
  static String _formatDate(DateTime? date) => date != null ? DateFormat('dd/MM/yyyy').format(date) : '';

  static Future<List<int>> fillAnnexe05({
    required Beneficiaire b, required String montantChiffre, required String montantLettre,
    required bool isT1, required bool isT2,
  }) async {
    final ByteData data = await rootBundle.load('assets/templates/Annexe_05_Officiel.pdf');
    final PdfDocument document = PdfDocument(inputBytes: data.buffer.asUint8List());
    final PdfForm form = document.form;

    for (int i = 0; i < form.fields.count; i++) {
      final field = form.fields[i];
      if (field == null) continue;

      if (field is PdfTextBoxField) {
        if (field.name == 'Code_beneficiare') field.text = b.code;
        if (field.name == 'nom_prenom_prenom_pere_benificiare') field.text = b.nomPrenom;
        if (field.name == 'adresse_beneficiare') field.text = b.adresse;
        if (field.name == 'Dernier_cinq_chiffre_code_beneficiare') field.text = b.last5;
        if (field.name == 'date_decision') field.text = _formatDate(b.dateDecision);
        if (field.name == 'Numero_ccp') field.text = b.numeroCcp;
        if (field.name == 'Montant_en_chiffre') field.text = montantChiffre;
        if (field.name == 'MONTANT_EN_LETTRE') field.text = montantLettre;
      } else if (field is PdfCheckBoxField) {
        if (field.name == 'Premiere_TRANCHE') field.isChecked = isT1;
        if (field.name == 'Deuxième_TRANCHE') field.isChecked = isT2;
      }
    }
    final bytes = await document.save();
    document.dispose();
    return bytes;
  }

  static Future<List<int>> fillAnnexe06({
    required AnnexeRequest req, required AnnexeLogic logic,
    required String wilaya, required String daira, required String commune,
  }) async {
    final ByteData data = await rootBundle.load('assets/templates/Annexe_06_Officiel.pdf');
    final PdfDocument document = PdfDocument(inputBytes: data.buffer.asUint8List());
    final PdfForm form = document.form;
    final b = req.beneficiaire;

    for (int i = 0; i < form.fields.count; i++) {
      final field = form.fields[i];
      if (field == null) continue;

      if (field is PdfTextBoxField) {
        if (field.name == 'Wilaya') field.text = wilaya;
        if (field.name == 'Daira') field.text = daira;
        if (field.name == 'Commune') field.text = commune;
        if (field.name == 'Nom_subdivisionnaire') field.text = req.subdivisionnaire;
        if (field.name == 'nom_prenom_prenom_pere_benificiare') field.text = b.nomPrenom;
        if (field.name == 'adresse_beneficiare') field.text = b.adresse;
        if (field.name == 'Dernier_cinq_chiffre_code_beneficiare') field.text = b.last5;
        if (field.name == 'date_decision') field.text = _formatDate(b.dateDecision);
        if (field.name == 'Date_visite') field.text = _formatDate(req.dateVisite);
        if (field.name == 'date_elaboration_de_pv') field.text = _formatDate(req.datePV);
        if (field.name == 'Numero_permis_de_construire') field.text = req.numeroPermis;
        if (field.name == 'Date_permis_de_construire') field.text = _formatDate(req.datePermis);
        if (field.name == 'Type_de_travaux_1_tranche') field.text = logic.rubrique1;
        if (field.name == 'Type_de_travaux_2_tranche') field.text = logic.rubrique2;
        if (field.name == 'Pourcentage_de_travaux_1_tranche_en_chiffre') field.text = logic.pct1Num;
        if (field.name == 'Pourcentage_de_travaux_2_tranche_en_chiffre') field.text = logic.pct2Num;
        if (field.name == 'Pourcentage_de_travaux_1_tranche_en_lettre') field.text = logic.pct1Txt;
        if (field.name == 'Pourcentage_de_travaux_2_tranche_en_lettre') field.text = logic.pct2Txt;
      } else if (field is PdfCheckBoxField) {
        if (field.name == 'Premiere_tranche') field.isChecked = logic.isT1;
        if (field.name == 'Deuxième_tranche') field.isChecked = logic.isT2;
      }
    }
    final bytes = await document.save();
    document.dispose();
    return bytes;
  }
}