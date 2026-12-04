import 'package:intl/intl.dart';

class Beneficiaire {
  int? id;
  String code;
  String nomPrenom;
  String adresse;
  String numeroCcp;
  DateTime dateDecision;

  Beneficiaire({
    this.id,
    required this.code,
    required this.nomPrenom,
    required this.adresse,
    required this.numeroCcp,
    required this.dateDecision,
  });

  String get last5 => code.length >= 5 ? code.substring(code.length - 5) : code;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'code': code,
      'nomPrenom': nomPrenom,
      'adresse': adresse,
      'numeroCcp': numeroCcp,
      'dateDecision': DateFormat('yyyy-MM-dd').format(dateDecision),
    };
  }

  factory Beneficiaire.fromMap(Map<String, dynamic> map) {
    return Beneficiaire(
      id: map['id'],
      code: map['code'],
      nomPrenom: map['nomPrenom'],
      adresse: map['adresse'],
      numeroCcp: map['numeroCcp'],
      dateDecision: DateTime.parse(map['dateDecision']),
    );
  }
}