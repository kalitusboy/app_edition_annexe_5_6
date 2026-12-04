import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:url_launcher/url_launcher.dart'; // <--- تمت الإضافة

import 'models/beneficiaire.dart';
import 'models/annexe_request.dart';
import 'services/database_service.dart';
import 'services/logic_service.dart';
import 'services/pdf_filler.dart';

void main() {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  
  // SyncfusionLicense.registerLicense('YOUR_KEY_HERE');
  
  runApp(const HabitatRuralApp());
}

class HabitatRuralApp extends StatelessWidget {
  const HabitatRuralApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Habitat Rural',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1976D2)),
        scaffoldBackgroundColor: const Color(0xFFF0F4F8),
        textTheme: GoogleFonts.tajawalTextTheme(),
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0; 

  // دالة إظهار نافذة "حول البرنامج"
  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          contentPadding: const EdgeInsets.all(24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.home_work, size: 60, color: Color(0xFF1976D2)),
              const SizedBox(height: 16),
              Text(
                'نظام ملاحق السكن الريفي',
                style: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'الإصدار 1.0.0',
                style: TextStyle(color: Colors.grey[600], fontSize: 14),
              ),
              const Divider(height: 30),
              Text(
                'تطبيق مخصص لتعبئة الملاحق الإدارية (05 و 06) آلياً وتسهيل العمل الميداني.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[800], height: 1.5),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4F8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text('تطوير', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(
                      '[HAMITI NASSIM]', // <--- ضع اسمك هنا
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final Uri emailLaunchUri = Uri(
                          scheme: 'mailto',
                          path: '[nas.hamiti89@gmail.com]', // <--- ضع بريدك هنا
                        );
                        if (!await launchUrl(emailLaunchUri)) {
                          debugPrint('Could not launch email');
                        }
                      },
                      child: Text(
                        '[nas.hamiti89@gmail.com]', // <--- ضع بريدك هنا
                        style: const TextStyle(
                          color: Color(0xFF1976D2),
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('إغلاق', style: TextStyle(fontSize: 16)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isWide = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            const Icon(Icons.home_work, color: Color(0xFF1976D2)),
            const SizedBox(width: 10),
            Text('نظام ملاحق السكن الريفي', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.black87)),
          ],
        ),
        actions: [
          // زر المعلومات الجديد
          IconButton(
            icon: const Icon(Icons.info_outline, color: Color(0xFF1976D2)),
            tooltip: 'حول البرنامج',
            onPressed: () => _showAboutDialog(context),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: Row(
        children: [
          if (isWide)
            NavigationRail(
              backgroundColor: Colors.white,
              selectedIndex: _selectedIndex,
              onDestinationSelected: (int index) => setState(() => _selectedIndex = index),
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(icon: Icon(Icons.description), label: Text('ملحق 05')),
                NavigationRailDestination(icon: Icon(Icons.picture_as_pdf), label: Text('ملحق 06')),
              ],
            ),
          Expanded(
            child: AnnexForm(isAnnexe06: _selectedIndex == 1),
          ),
        ],
      ),
      bottomNavigationBar: !isWide
          ? BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: (index) => setState(() => _selectedIndex = index),
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.description), label: 'ملحق 05'),
                BottomNavigationBarItem(icon: Icon(Icons.picture_as_pdf), label: 'ملحق 06'),
              ],
            )
          : null,
    );
  }
}

// ==================== واجهة إدخال البيانات ====================
class AnnexForm extends StatefulWidget {
  final bool isAnnexe06;
  const AnnexForm({super.key, required this.isAnnexe06});

  @override
  State<AnnexForm> createState() => _AnnexFormState();
}

class _AnnexFormState extends State<AnnexForm> {
  final _codeCtrl = TextEditingController();
  final _nomCtrl = TextEditingController();
  final _adresseCtrl = TextEditingController();
  final _ccpCtrl = TextEditingController();
  final _permisNumCtrl = TextEditingController();
  
  DateTime _dateDecision = DateTime.now();
  DateTime _datePermis = DateTime.now();
  bool _isLoading = false;

  void _searchBeneficiaire() async {
    if (_codeCtrl.text.length < 5) return;
    final last5 = _codeCtrl.text.substring(_codeCtrl.text.length - 5);
    final b = await DatabaseService.searchByLast5(last5);
    
    if (b != null) {
      setState(() {
        _nomCtrl.text = b.nomPrenom;
        _adresseCtrl.text = b.adresse;
        _ccpCtrl.text = b.numeroCcp;
        _dateDecision = b.dateDecision;
        _codeCtrl.text = b.code;
      });
      _showMsg("تم العثور على المستفيد بنجاح");
    } else {
      _showMsg("لم يتم العثور على مستفيد بهذه الأرقام", isError: true);
    }
  }

  void _generatePdf() async {
    if (_codeCtrl.text.isEmpty || _nomCtrl.text.isEmpty || _ccpCtrl.text.isEmpty) {
      _showMsg("يرجى تعبئة الحقول الإجبارية (الرقم، الاسم، CCP)", isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final b = Beneficiaire(
        code: _codeCtrl.text,
        nomPrenom: _nomCtrl.text,
        adresse: _adresseCtrl.text,
        numeroCcp: _ccpCtrl.text,
        dateDecision: _dateDecision,
      );

      await DatabaseService.saveBeneficiaire(b);

      final req = AnnexeRequest(
        beneficiaire: b,
        annexeType: widget.isAnnexe06 ? AnnexeType.Annexe06 : AnnexeType.Annexe05,
        dateDemande: DateTime.now(),
        dateVisite: DateTime.now(),
        datePV: DateTime.now(),
        numeroPermis: _permisNumCtrl.text,
        datePermis: _datePermis,
        subdivisionnaire: "AMRANI AHMED", 
      );

      final logic = LogicService.compute(
        totalAmount: 700000, 
        pctT1: 60, 
        pctT2: 40, 
        request: req
      );

      List<int> pdfBytes;
      if (widget.isAnnexe06) {
        pdfBytes = await PdfFiller.fillAnnexe06(
          req: req, 
          logic: logic, 
          wilaya: "MEDEA", 
          daira: "TABLAT", 
          commune: "DEUX BASSINS"
        );
      } else {
        pdfBytes = await PdfFiller.fillAnnexe05(
          b: b,
          montantChiffre: logic.amountNum,
          montantLettre: logic.amountTxt,
          isT1: logic.isT1,
          isT2: logic.isT2,
        );
      }

      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/Annexe_${widget.isAnnexe06 ? "06" : "05"}_${b.last5}.pdf');
      await file.writeAsBytes(pdfBytes);

      await Share.shareXFiles([XFile(file.path)], text: 'ملحق ${widget.isAnnexe06 ? "06" : "05"} - ${b.nomPrenom}');

    } catch (e) {
      _showMsg("حدث خطأ: $e", isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showMsg(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: isError ? Colors.red : Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.isAnnexe06 ? 'تحرير محضر معاينة الأشغال (Annexe 06)' : 'طلب صب الإعانة (Annexe 05)',
                    style: GoogleFonts.cairo(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1976D2)),
                  ),
                  const Divider(height: 40, thickness: 2),
                  
                  Row(
                    children: [
                      Expanded(child: _buildTextField('رقم المقرر (Code)', _codeCtrl, onChanged: (v) {
                        if (v.length >= 5) _searchBeneficiaire();
                      })),
                      const SizedBox(width: 20),
                      Expanded(child: _buildTextField('الاسم واللقب', _nomCtrl)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(child: _buildTextField('العنوان', _adresseCtrl)),
                      const SizedBox(width: 20),
                      Expanded(child: _buildTextField('رقم CCP', _ccpCtrl)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(child: _buildDatePicker('تاريخ القرار', _dateDecision, (d) => setState(() => _dateDecision = d))),
                      if (widget.isAnnexe06) ...[
                        const SizedBox(width: 20),
                        Expanded(child: _buildTextField('رقم رخصة البناء', _permisNumCtrl)),
                        const SizedBox(width: 20),
                        Expanded(child: _buildDatePicker('تاريخ الرخصة', _datePermis, (d) => setState(() => _datePermis = d))),
                      ],
                    ],
                  ),
                  
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _generatePdf,
                      icon: _isLoading ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.save),
                      label: Text(_isLoading ? 'جاري التوليد...' : 'توليد وحفظ PDF', style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1976D2),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {Function(String)? onChanged}) {
    return TextFormField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }

  Widget _buildDatePicker(String label, DateTime date, Function(DateTime) onDateChanged) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context, 
          initialDate: date, 
          firstDate: DateTime(2000), 
          lastDate: DateTime(2030)
        );
        if (picked != null) onDateChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.grey[50],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          suffixIcon: const Icon(Icons.calendar_today, size: 20),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        child: Text(DateFormat('dd/MM/yyyy').format(date)),
      ),
    );
  }
}
