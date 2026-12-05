import 'beneficiaire.dart';

enum TrancheType { T1Only, T2Only, Both }
enum BuildingType { Talia, Ardhi }
enum AnnexeType { Annexe05, Annexe06 }

class AnnexeRequest {
  Beneficiaire beneficiaire;
  AnnexeType annexeType;
  TrancheType tranche;
  BuildingType building;
  DateTime? dateVisite;
  DateTime? datePV;
  String subdivisionnaire;
  String numeroPermis;
  DateTime datePermis;
  
  // هذه الحقول يجب أن تكون موجودة هنا
  String observation1;
  String observation2;
  String observationComp;

  AnnexeRequest({
    required this.beneficiaire,
    this.annexeType = AnnexeType.Annexe05,
    this.tranche = TrancheType.Both,
    this.building = BuildingType.Talia,
    this.dateVisite,
    this.datePV,
    this.subdivisionnaire = "",
    this.numeroPermis = "",
    DateTime? datePermis,
    this.observation1 = "",
    this.observation2 = "",
    this.observationComp = "",
  }) : datePermis = datePermis ?? DateTime.now();
}
