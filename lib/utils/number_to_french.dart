import 'package:intl/intl.dart';

class NumberToFrenchWords {
  static const List<String> _units = ["", "UN", "DEUX", "TROIS", "QUATRE", "CINQ", "SIX", "SEPT", "HUIT", "NEUF", "DIX", "ONZE", "DOUZE", "TREIZE", "QUATORZE", "QUINZE", "SEIZE", "DIX-SEPT", "DIX-HUIT", "DIX-NEUF"];
  static const List<String> _tens = ["", "", "VINGT", "TRENTE", "QUARANTE", "CINQUANTE", "SOIXANTE", "SOIXANTE", "QUATRE-VINGT", "QUATRE-VINGT"];

  static String convert(int num) {
    if (num == 0) return "ZERO";
    String result = "";
    int million = num ~/ 1000000;
    int thousand = (num % 1000000) ~/ 1000;
    int rest = num % 1000;

    if (million > 0) {
      result += (million == 1 ? "UN MILLION" : "${_below1000(million)} MILLIONS") + " ";
    }
    if (thousand > 0) {
      result += (thousand == 1 ? "MILLE" : "${_below1000(thousand)} MILLE") + " ";
    }
    if (rest > 0) {
      result += _below1000(rest);
    }
    return result.trim();
  }

  static String _below1000(int n) {
    String res = "";
    int h = n ~/ 100;
    int r = n % 100;
    
    if (h > 0) {
      if (h == 1) {
        res += "CENT";
      } else {
        res += "${_units[h]} CENT${(r == 0 && h > 1) ? "S" : ""}";
      }
    }
    if (r > 0) {
      if (res.isNotEmpty) res += " ";
      if (r < 20) return res + _units[r];
      int t = r ~/ 10;
      int u = r % 10;
      if (t == 7 || t == 9) {
        res += _tens[t] + (u == 1 && t == 7 ? " ET " : "-") + _units[10 + u];
      } else {
        res += _tens[t];
        if (u == 1 && t < 8) {
          res += " ET UN";
        } else if (u > 0) {
          res += "-${_units[u]}";
        } else if (t == 8) {
          res += "S";
        }
      }
    }
    return res;
  }

  static String formatAmount(double num) {
    final formatter = NumberFormat("#,##0.00", "fr_FR");
    String formatted = formatter.format(num);
    // استبدال الفواصل والمسافات لتطابق النموذج الرسمي (مثال: 420.000.00)
    return formatted.replaceAll(" ", ".").replaceAll(",", ".");
  }
}