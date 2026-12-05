import '../models/annexe_logic.dart';
import '../models/annexe_request.dart';
import '../utils/number_to_french.dart';

class LogicService {
  static AnnexeLogic compute({
    required double totalAmount,
    required int pctT1,
    required int pctT2,
    required AnnexeRequest request,
  }) {
    final logic = AnnexeLogic();
    
    final amt1 = (totalAmount * pctT1 / 100).roundToDouble();
    final amt2 = (totalAmount * pctT2 / 100).roundToDouble();
    
    double amount;
    switch (request.tranche) {
      case TrancheType.T1Only:
        amount = amt1;
        logic.pct1Num = "100 %"; logic.pct1Txt = "CENT POUR CENT";
        logic.pct2Num = "0 %"; logic.pct2Txt = "ZERO POUR CENT";
        break;
      case TrancheType.T2Only:
        amount = amt2;
        logic.pct1Num = "100 %"; logic.pct1Txt = "CENT POUR CENT";
        logic.pct2Num = "100 %"; logic.pct2Txt = "CENT POUR CENT";
        break;
      case TrancheType.Both:
        amount = totalAmount;
        logic.pct1Num = "100 %"; logic.pct1Txt = "CENT POUR CENT";
        logic.pct2Num = "100 %"; logic.pct2Txt = "CENT POUR CENT";
        break;
    }

    logic.amount = amount;
    logic.amountNum = NumberToFrenchWords.formatAmount(amount);
    logic.amountTxt = "${NumberToFrenchWords.convert(amount.toInt())} DINARS (EN LETTRES)";

    // العلاقة بين نوع البناء ومستوى الأشغال (كما في C#)
    if (request.building == BuildingType.Talia) {
      logic.rubrique1 = "ACHEVEMENT DES POTEAUX";
      logic.rubrique2 = "ACHEVEMENT DE PLANCHER";
    } else {
      logic.rubrique1 = "ACHEVEMENT DE PLATE-FORME";
      logic.rubrique2 = "ACHEVEMENT DES POTEAUX";
    }

    logic.isT1 = request.tranche != TrancheType.T2Only;
    logic.isT2 = request.tranche != TrancheType.T1Only;

    return logic;
  }
}