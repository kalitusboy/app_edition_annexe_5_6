import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/settings_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _textCtrl = TextEditingController();
  int _selectedCategory = 0;
  List<String> _currentList = [];
  bool _isLoading = true;

  @override
  void initState() { super.initState(); _loadData(); }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    List<String> data;
    switch (_selectedCategory) {
      case 0: data = await SettingsService.getWilayas(); break;
      case 1: data = await SettingsService.getDairas(); break;
      case 2: data = await SettingsService.getCommunes(); break;
      default: data = await SettingsService.getSubdivisionnaires(); break;
    }
    setState(() { _currentList = data; _isLoading = false; });
  }

  void _addItem() async {
    String val = _textCtrl.text.trim();
    if (val.isEmpty) return;
    switch (_selectedCategory) {
      case 0: await SettingsService.addWilaya(val); break;
      case 1: await SettingsService.addDaira(val); break;
      case 2: await SettingsService.addCommune(val); break;
      default: await SettingsService.addSubdivisionnaire(val); break;
    }
    _textCtrl.clear(); _loadData();
  }

  void _removeItem(String val) async {
    switch (_selectedCategory) {
      case 0: await SettingsService.removeWilaya(val); break;
      case 1: await SettingsService.removeDaira(val); break;
      case 2: await SettingsService.removeCommune(val); break;
      default: await SettingsService.removeSubdivisionnaire(val); break;
    }
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('الإعدادات', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)), backgroundColor: Colors.white),
      backgroundColor: const Color(0xFFF0F4F8),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildTab(0, 'الولايات'), _buildTab(1, 'الدوائر'),
                  _buildTab(2, 'البلديات'), _buildTab(3, 'الموظفون'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: TextField(controller: _textCtrl, decoration: InputDecoration(hintText: 'إضافة عنصر جديد...', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
                const SizedBox(width: 10),
                ElevatedButton(onPressed: _addItem, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1976D2), foregroundColor: Colors.white, padding: const EdgeInsets.all(16)), child: const Icon(Icons.add)),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: _isLoading ? const Center(child: CircularProgressIndicator()) : Card(
                elevation: 2, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListView.separated(
                  itemCount: _currentList.length,
                  separatorBuilder: (c, i) => const Divider(height: 1),
                  itemBuilder: (context, index) => ListTile(
                    title: Text(_currentList[index], style: GoogleFonts.cairo()),
                    trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _removeItem(_currentList[index])),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(int index, String title) {
    final isSelected = _selectedCategory == index;
    return Padding(
      padding: const EdgeInsets.only(left: 8.0),
      child: ChoiceChip(
        label: Text(title, style: GoogleFonts.cairo(color: isSelected ? Colors.white : Colors.black87)),
        selected: isSelected, selectedColor: const Color(0xFF1976D2), backgroundColor: Colors.white,
        onSelected: (val) { setState(() => _selectedCategory = index); _loadData(); },
      ),
    );
  }
}