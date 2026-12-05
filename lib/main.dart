import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:url_launcher/url_launcher.dart';

import 'models/beneficiaire.dart';
import 'models/annexe_request.dart';
import 'models/annexe_logic.dart';
import 'services/database_service.dart';
import 'services/logic_service.dart';
import 'services/pdf_filler.dart';
import 'services/settings_service.dart';
import 'screens/settings_screen.dart';

void main() {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  runApp(const HabitatRuralApp());
}

class HabitatRuralApp extends StatelessWidget {
  const HabitatRuralApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Habitat Rural', debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1976D2)), scaffoldBackgroundColor: const Color(0xFFF0F4F8), textTheme: GoogleFonts.tajawalTextTheme()),
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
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
  Key _formKey = UniqueKey(); 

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
              Text('نظام ملاحق السكن الريفي', style: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('الإصدار 1.4.0', style: TextStyle(color: Colors.grey[600], fontSize: 14)),
              const Divider(height: 30),
              Text('تطبيق مخصص لتعبئة الملاحق الإدارية (05 و 06) آلياً وتسهيل العمل الميداني.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[800], height: 1.5)),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFFF0F4F8), borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    Text('تطوير', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                    const SizedBox(height: 4),
                    Text('حميتي نسيم', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final Uri emailLaunchUri = Uri(scheme: 'mailto', path: 'nas.hamiti89@gmail.com');
                        if (!await launchUrl(emailLaunchUri)) debugPrint('Could not launch email');
                      },
                      child: const Text('nas.hamiti89@gmail.com', style: TextStyle(color: Color(0xFF1976D2), decoration: TextDecoration.underline)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إغلاق', style: TextStyle(fontSize: 16)))],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isWide = MediaQuery.of(context).size.width > 800;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        title: Row(children: [const Icon(Icons.home_work, color: Color(0xFF1976D2)), const SizedBox(width: 10), Text('نظام ملاحق السكن الريفي', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.black87))]),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Color(0xFF1976D2)), tooltip: 'الإعدادات',
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsScreen()));
              setState(() { _formKey = UniqueKey(); }); 
            },
          ),
          IconButton(icon: const Icon(Icons.info_outline, color: Color(0xFF1976D2)), tooltip: 'حول البرنامج', onPressed: () => _showAboutDialog(context)),
          const SizedBox(width: 10),
        ],
      ),
      body: Row(
        children: [
          if (isWide) NavigationRail(
            backgroundColor: Colors.white, selectedIndex: _selectedIndex,
            onDestinationSelected: (int index) => setState(() => _selectedIndex = index),
            labelType: NavigationRailLabelType.all,
            destinations: const [
              NavigationRailDestination(icon: Icon(Icons.description), label: Text('ملحق 05')),
              NavigationRailDestination(icon: Icon(Icons.picture_as_pdf), label: Text('ملحق 06')),
            ],
          ),
          Expanded(child: AnnexForm(key: _formKey, isAnnexe06: _selectedIndex == 1)),
        ],
      ),
      bottomNavigationBar: !isWide ? BottomNavigationBar(
        currentIndex: _selectedIndex, onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.description), label: 'ملحق 05'),
          BottomNavigationBarItem(icon: Icon(Icons.picture_as_pdf), label: 'ملحق 06'),
        ],
      ) : null,
    );
  }
}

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
  
  // الحقول الجديدة للملاحظات
  final _obs1Ctrl = TextEditingController();
  final _obs2Ctrl = TextEditingController();
  final _obsCompCtrl = TextEditingController();
  
  DateTime _dateDecision = DateTime.now();
  DateTime _datePermis = DateTime.now();
  
  DateTime? _dateDemande;
  DateTime? _dateVisite;
  DateTime? _datePV;

  bool _isLoading = false;
  bool _isDataLoading = true;

  List<String> _wilayas = [];
  List<String> _dairas = [];
  List<String> _communes = [];
  List<String> _subdivisionnaires = [];

  String? _wilaya, _daira, _commune, _subdivisionnaire;
  
  BuildingType _buildingType = BuildingType.Talia;
  TrancheType _trancheType = TrancheType.T1Only;
  AnnexeLogic? _previewLogic;

  @override
  void initState() { 
    super.initState(); 
    _loadSettings(); 
    _updatePreviewLogic(); 
  }

  @override
  void dispose() {
    // تنظيف الذاكرة
    _codeCtrl.dispose();
    _nomCtrl.dispose();
    _adresseCtrl.dispose();
    _ccpCtrl.dispose();
    _permisNumCtrl.dispose();
    _obs1Ctrl.dispose();
    _obs2Ctrl.dispose();
    _obsCompCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final w = await SettingsService.getWilayas();
    final d = await SettingsService.getDairas();
    final c = await SettingsService.getCommunes();
    final s = await SettingsService.getSubdivisionnaires();

    setState(() {
      _wilayas = w; _dairas = d; _communes = c; _subdivisionnaires = s;
      _wilaya = _wilayas.isNotEmpty ? _wilayas.first : null;
      _daira = _dairas.isNotEmpty ? _dairas.first : null;
      _commune = _communes.isNotEmpty ? _communes.first : null;
      _subdivisionnaire = _subdivisionnaires.isNotEmpty ? _subdivisionnaires.first : null;
      _isDataLoading = false;
    });
  }

  void _updatePreviewLogic() {
    final req = AnnexeRequest(
      beneficiaire: Beneficiaire(code: '', nomPrenom: '', adresse: '', numeroCcp: '', dateDecision: DateTime.now()),
      tranche: _trancheType, building: _buildingType,
    );
    setState(() { _previewLogic = LogicService.compute(totalAmount: 700000, pctT1: 60, pctT2: 40, request: req); });
  }

  void _searchBeneficiaire() async {
    if (_codeCtrl.text.isEmpty) return;
    final exactMatch = await DatabaseService.searchByCode(_codeCtrl.text.trim());
    if (exactMatch != null) { _fillFormWithBeneficiaire(exactMatch); return; }

    if (_codeCtrl.text.length >= 5) {
      final last5 = _codeCtrl.text.substring(_codeCtrl.text.length - 5);
      final matches = await DatabaseService.searchByLast5(last5);
      if (matches.isEmpty) {
        _showMsg("مستفيد جديد، يرجى تعبئة البيانات");
      } else if (matches.length == 1) {
        _fillFormWithBeneficiaire(matches.first);
      } else {
        _showMsg("يوجد ${matches.length} مستفيدين بهذه الأرقام. يرجى كتابة الرمز كاملاً للتمييز.", isError: true);
      }
    }
  }

  void _fillFormWithBeneficiaire(Beneficiaire b) {
    setState(() {
      _nomCtrl.text = b.nomPrenom;
      _adresseCtrl.text = b.adresse;
      _ccpCtrl.text = b.numeroCcp;
      _dateDecision = b.dateDecision;
      _codeCtrl.text = b.code;
    });
    _showMsg("تم العثور على المستفيد");
  }

  void _generatePdf() async {
    if (_codeCtrl.text.isEmpty || _nomCtrl.text.isEmpty || _ccpCtrl.text.isEmpty) { _showMsg("يرجى تعبئة الحقول الإجبارية", isError: true); return; }
    setState(() => _isLoading = true);

    try {
      final b = Beneficiaire(code: _codeCtrl.text, nomPrenom: _nomCtrl.text, adresse: _adresseCtrl.text, numeroCcp: _ccpCtrl.text, dateDecision: _dateDecision);
      await DatabaseService.saveBeneficiaire(b);
      
      final req = AnnexeRequest(
        beneficiaire: b, 
        annexeType: widget.isAnnexe06 ? AnnexeType.Annexe06 : AnnexeType.Annexe05,
        dateVisite: _dateVisite, 
        datePV: _datePV, 
        numeroPermis: _permisNumCtrl.text, 
        datePermis: _datePermis,
        subdivisionnaire: _subdivisionnaire ?? "", 
        building: _buildingType, 
        tranche: _trancheType,
        // تمرير الملاحظات هنا
        observation1: _obs1Ctrl.text,
        observation2: _obs2Ctrl.text,
        observationComp: _obsCompCtrl.text,
      );

      final logic = LogicService.compute(totalAmount: 700000, pctT1: 60, pctT2: 40, request: req);

      List<int> pdfBytes;
      if (widget.isAnnexe06) {
        pdfBytes = await PdfFiller.fillAnnexe06(req: req, logic: logic, wilaya: _wilaya ?? "", daira: _daira ?? "", commune: _commune ?? "");
        await DatabaseService.savePV(b.code, _dateVisite ?? DateTime.now(), req.numeroPermis);
      } else {
        pdfBytes = await PdfFiller.fillAnnexe05(
          b: b, montantChiffre: logic.amountNum, montantLettre: logic.amountTxt, 
          isT1: logic.isT1, isT2: logic.isT2, 
          dateDemande: _dateDemande, 
        );
        await DatabaseService.saveDemande(b.code, _dateDemande ?? DateTime.now(), logic.amount, _getTrancheLabel(_trancheType));
      }

      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/Annexe_${widget.isAnnexe06 ? "06" : "05"}_${b.last5}.pdf');
      await file.writeAsBytes(pdfBytes);
      await Share.shareXFiles([XFile(file.path)], text: 'ملحق ${widget.isAnnexe06 ? "06" : "05"} - ${b.nomPrenom}');
    } catch (e) { _showMsg("حدث خطأ: $e", isError: true); } finally { setState(() => _isLoading = false); }
  }

  void _showMsg(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: isError ? Colors.red : Colors.green));
  }

  @override
  Widget build(BuildContext context) {
    if (_isDataLoading) return const Center(child: CircularProgressIndicator());
    bool isNarrow = MediaQuery.of(context).size.width < 600;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Card(
            elevation: 4, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.isAnnexe06 ? 'تحرير محضر معاينة الأشغال (Annexe 06)' : 'طلب صب الإعانة (Annexe 05)', style: GoogleFonts.cairo(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1976D2))),
                  const Divider(height: 40, thickness: 2),
                  
                  // الحقول الجغرافية
                  if (isNarrow) ...[
                    _buildDropdown('الولاية', _wilaya, _wilayas, (val) => setState(() => _wilaya = val)),
                    const SizedBox(height: 15),
                    _buildDropdown('الدائرة', _daira, _dairas, (val) => setState(() => _daira = val)),
                    const SizedBox(height: 15),
                    _buildDropdown('البلدية', _commune, _communes, (val) => setState(() => _commune = val)),
                  ] else ...[
                    Row(children: [
                      Expanded(child: _buildDropdown('الولاية', _wilaya, _wilayas, (val) => setState(() => _wilaya = val))),
                      const SizedBox(width: 20),
                      Expanded(child: _buildDropdown('الدائرة', _daira, _dairas, (val) => setState(() => _daira = val))),
                      const SizedBox(width: 20),
                      Expanded(child: _buildDropdown('البلدية', _commune, _communes, (val) => setState(() => _commune = val))),
                    ]),
                  ],
                  const SizedBox(height: 20),

                  // بيانات المستفيد
                  if (isNarrow) ...[
                    _buildCodeField(),
                    const SizedBox(height: 15),
                    _buildTextField('الاسم واللقب', _nomCtrl),
                    const SizedBox(height: 15),
                    _buildTextField('العنوان', _adresseCtrl),
                    const SizedBox(height: 15),
                    _buildTextField('رقم CCP', _ccpCtrl),
                  ] else ...[
                    Row(children: [
                      Expanded(child: _buildCodeField()),
                      const SizedBox(width: 20),
                      Expanded(child: _buildTextField('الاسم واللقب', _nomCtrl)),
                    ]),
                    const SizedBox(height: 20),
                    Row(children: [
                      Expanded(child: _buildTextField('العنوان', _adresseCtrl)),
                      const SizedBox(width: 20),
                      Expanded(child: _buildTextField('رقم CCP', _ccpCtrl)),
                    ]),
                  ],
                  const SizedBox(height: 20),
                  
                  // التواريخ
                  if (isNarrow) ...[
                    _buildDatePicker('تاريخ القرار', _dateDecision, (d) => setState(() => _dateDecision = d ?? DateTime.now())),
                    if (widget.isAnnexe06) ...[
                      const SizedBox(height: 15),
                      _buildTextField('رقم رخصة البناء', _permisNumCtrl),
                      const SizedBox(height: 15),
                      _buildDatePicker('تاريخ الرخصة', _datePermis, (d) => setState(() => _datePermis = d ?? DateTime.now())),
                      const SizedBox(height: 15),
                      _buildDatePicker('تاريخ المعاينة (اختياري)', _dateVisite, (d) => setState(() => _dateVisite = d), allowClear: true),
                      const SizedBox(height: 15),
                      _buildDatePicker('تاريخ تحرير المحضر (اختياري)', _datePV, (d) => setState(() => _datePV = d), allowClear: true),
                    ] else ...[
                      const SizedBox(height: 15),
                      _buildDatePicker('تاريخ الطلب (اختياري)', _dateDemande, (d) => setState(() => _dateDemande = d), allowClear: true),
                    ]
                  ] else ...[
                    Row(children: [
                      Expanded(child: _buildDatePicker('تاريخ القرار', _dateDecision, (d) => setState(() => _dateDecision = d ?? DateTime.now()))),
                      if (widget.isAnnexe06) ...[
                        const SizedBox(width: 20),
                        Expanded(child: _buildTextField('رقم رخصة البناء', _permisNumCtrl)),
                        const SizedBox(width: 20),
                        Expanded(child: _buildDatePicker('تاريخ الرخصة', _datePermis, (d) => setState(() => _datePermis = d ?? DateTime.now()))),
                      ] else ...[
                        const SizedBox(width: 20),
                        Expanded(child: _buildDatePicker('تاريخ الطلب (اختياري)', _dateDemande, (d) => setState(() => _dateDemande = d), allowClear: true)),
                      ],
                    ]),
                    if (widget.isAnnexe06) ...[
                      const SizedBox(height: 20),
                      Row(children: [
                        Expanded(child: _buildDatePicker('تاريخ المعاينة (اختياري)', _dateVisite, (d) => setState(() => _dateVisite = d), allowClear: true)),
                        const SizedBox(width: 20),
                        Expanded(child: _buildDatePicker('تاريخ تحرير المحضر (اختياري)', _datePV, (d) => setState(() => _datePV = d), allowClear: true)),
                      ]),
                    ]
                  ],

                  const SizedBox(height: 20),
                  const Divider(),

                  // البناء والمعاينة
                  if (isNarrow) ...[
                    if (widget.isAnnexe06) ...[
                      _buildDropdown('الموظف المكلف بالمعاينة', _subdivisionnaire, _subdivisionnaires, (val) => setState(() => _subdivisionnaire = val)),
                      const SizedBox(height: 15),
                    ],
                    _buildDropdown('نوع البناء', _buildingType == BuildingType.Talia ? 'Talia (تعلية)' : 'Ardhi (بناء أرضي)', ["Talia (تعلية)", "Ardhi (بناء أرضي)"], (val) {
                      setState(() { _buildingType = val!.contains('Talia') ? BuildingType.Talia : BuildingType.Ardhi; _updatePreviewLogic(); });
                    }),
                    const SizedBox(height: 15),
                    _buildDropdown('الشطر المطلوب', _getTrancheLabel(_trancheType), ["الشطر الأول", "الشطر الثاني", "الشطران معاً"], (val) {
                      setState(() {
                        if (val == "الشطر الأول") _trancheType = TrancheType.T1Only;
                        else if (val == "الشطر الثاني") _trancheType = TrancheType.T2Only;
                        else _trancheType = TrancheType.Both;
                        _updatePreviewLogic();
                      });
                    }),
                  ] else ...[
                    Row(children: [
                      if (widget.isAnnexe06) ...[
                        Expanded(child: _buildDropdown('الموظف المكلف بالمعاينة', _subdivisionnaire, _subdivisionnaires, (val) => setState(() => _subdivisionnaire = val))),
                        const SizedBox(width: 20),
                      ],
                      Expanded(child: _buildDropdown('نوع البناء', _buildingType == BuildingType.Talia ? 'Talia (تعلية)' : 'Ardhi (بناء أرضي)', ["Talia (تعلية)", "Ardhi (بناء أرضي)"], (val) {
                        setState(() { _buildingType = val!.contains('Talia') ? BuildingType.Talia : BuildingType.Ardhi; _updatePreviewLogic(); });
                      })),
                      const SizedBox(width: 20),
                      Expanded(child: _buildDropdown('الشطر المطلوب', _getTrancheLabel(_trancheType), ["الشطر الأول", "الشطر الثاني", "الشطران معاً"], (val) {
                        setState(() {
                          if (val == "الشطر الأول") _trancheType = TrancheType.T1Only;
                          else if (val == "الشطر الثاني") _trancheType = TrancheType.T2Only;
                          else _trancheType = TrancheType.Both;
                          _updatePreviewLogic();
                        });
                      })),
                    ]),
                  ],

                  // المعاينة
                  if (_previewLogic != null) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: Colors.blue.withOpacity(0.05), border: Border.all(color: Colors.blue.withOpacity(0.2)), borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('معاينة تلقائية:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue[800])),
                          const SizedBox(height: 8),
                          Text('• الشطر الأول: ${_previewLogic!.rubrique1} - ${_previewLogic!.pct1Num}'),
                          Text('• الشطر الثاني: ${_previewLogic!.rubrique2} - ${_previewLogic!.pct2Num}'),
                        ],
                      ),
                    ),
                  ],

                  // ==========================================
                  // قسم الملاحظات (يظهر فقط في ملحق 06)
                  // ==========================================
                  if (widget.isAnnexe06) ...[
                    const SizedBox(height: 20),
                    const Divider(),
                    Text('الملاحظات (Observations)', style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1976D2))),
                    const SizedBox(height: 15),
                    _buildTextField('ملاحظات الشطر الأول', _obs1Ctrl),
                    const SizedBox(height: 15),
                    _buildTextField('ملاحظات الشطر الثاني', _obs2Ctrl),
                    const SizedBox(height: 15),
                    _buildTextField('ملاحظات تكميلية', _obsCompCtrl),
                  ],
                  // ==========================================
                  
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity, height: 55,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _generatePdf,
                      icon: _isLoading ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.save),
                      label: Text(_isLoading ? 'جاري التوليد...' : 'توليد وحفظ PDF', style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1976D2), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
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

  Widget _buildCodeField() {
    return TextFormField(
      controller: _codeCtrl,
      keyboardType: TextInputType.number,
      style: const TextStyle(fontSize: 14, letterSpacing: 1.2),
      onChanged: (v) { if (v.length >= 5) _searchBeneficiaire(); },
      decoration: InputDecoration(
        labelText: 'رقم المقرر (Code)',
        hintText: 'أدخل 17 رقماً أو آخر 5 أرقام',
        filled: true, fillColor: Colors.grey[50],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        suffixIcon: IconButton(icon: const Icon(Icons.search, color: Color(0xFF1976D2)), onPressed: _searchBeneficiaire),
      ),
    );
  }

  String _getTrancheLabel(TrancheType t) {
    if (t == TrancheType.T1Only) return "الشطر الأول";
    if (t == TrancheType.T2Only) return "الشطر الثاني";
    return "الشطران معاً";
  }

  Widget _buildTextField(String label, TextEditingController controller, {Function(String)? onChanged}) {
    return TextFormField(
      controller: controller, onChanged: onChanged,
      decoration: InputDecoration(labelText: label, filled: true, fillColor: Colors.grey[50], border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16)),
    );
  }

  Widget _buildDropdown(String label, String? value, List<String> items, Function(String?) onChanged) {
    if (items.isEmpty) {
      return InputDecorator(decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()), child: const Text('لا توجد بيانات، أضف من الإعدادات', style: TextStyle(color: Colors.red, fontSize: 12)));
    }
    String? safeValue = items.contains(value) ? value : items.first;
    return DropdownButtonFormField<String>(
      value: safeValue,
      decoration: InputDecoration(labelText: label, filled: true, fillColor: Colors.grey[50], border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16)),
      items: items.map((String item) => DropdownMenuItem<String>(value: item, child: Text(item, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildDatePicker(String label, DateTime? date, Function(DateTime?) onDateChanged, {bool allowClear = false}) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context, 
          initialDate: date ?? DateTime.now(), 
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
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          suffixIcon: date != null && allowClear 
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 20, color: Colors.red),
                  onPressed: () => onDateChanged(null),
                  tooltip: 'مسح التاريخ',
                )
              : const Icon(Icons.calendar_today, size: 20),
        ),
        child: Text(
          date != null ? DateFormat('dd/MM/yyyy').format(date) : 'اتركه فارغاً للطباعة اليدوية', 
          style: TextStyle(color: date != null ? Colors.black : Colors.grey, fontSize: date != null ? 14 : 12)
        ),
      ),
    );
  }
}