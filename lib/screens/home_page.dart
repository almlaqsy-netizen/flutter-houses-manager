import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/house.dart';
import '../services/houses_api_service.dart';
import 'edit_house_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  static const MethodChannel _dialerChannel = MethodChannel(
    'com.example.houses_app/dialer',
  );

  final HousesApiService _api = HousesApiService();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _minPriceController = TextEditingController();
  final TextEditingController _maxPriceController = TextEditingController();

  String _selectedType = 'buy';
  int _currentPage = 1;
  int _totalPages = 1;
  static const int _pageSize = 5;

  List<House> _houses = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    reloadHouses(page: 1);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  Future<void> reloadHouses({
    String? query,
    String? minPrice,
    String? maxPrice,
    int? page,
  }) async {
    final q = query ?? _searchController.text;
    final minP = minPrice ?? _minPriceController.text;
    final maxP = maxPrice ?? _maxPriceController.text;
    final targetPage = page ?? _currentPage;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await _api.getHousesPage(
        type: _selectedType,
        page: targetPage,
        pageSize: _pageSize,
        query: q,
        minPrice: minP,
        maxPrice: maxP,
      );
      if (!mounted) return;
      setState(() {
        _houses = result.houses;
        _currentPage = result.page;
        _totalPages = result.totalPages;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String _formatPhoneForDial(String rawPhone) {
    final cleaned = rawPhone.trim().replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return '';
    if (!cleaned.startsWith('0') &&
        !cleaned.startsWith('+') &&
        cleaned.length == 9) {
      return '0$cleaned';
    }
    return cleaned;
  }

  Future<void> _callPhone(String rawPhone) async {
    final phone = _formatPhoneForDial(rawPhone);
    if (phone.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('رقم الهاتف غير متوفر')));
      return;
    }

    try {
      await _dialerChannel.invokeMethod('dialNumber', {'phone': phone});
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر فتح تطبيق الاتصال: ${e.message ?? ''}')),
      );
    }
  }

  Future<void> _copyHouseDetails(House house) async {
    final price = house.displayPrice(mode: _selectedType);
    final desc = house.description.trim().isEmpty
        ? 'لا يوجد'
        : house.description.trim();

    final detailsText = ['الشرح: $desc', 'السعر: $price'].join('\n');

    await Clipboard.setData(ClipboardData(text: detailsText));
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم نسخ تفاصيل البيت والسعر')));
  }

  Future<void> _openEdit(House house) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EditHouseScreen(house: house)),
    );
    if (updated == true) {
      reloadHouses(page: _currentPage);
    }
  }

  Future<void> _confirmDelete(House house) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل تريد حذف سجل "${house.ownerName}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final ok = await _api.deleteHouse(house.id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'تم حذف السجل' : 'فشل حذف السجل')),
    );

    if (ok) {
      reloadHouses(page: _currentPage);
    }
  }

  Widget _buildPaginationBar() {
    if (_totalPages <= 1) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_totalPages, (index) {
            final pageNum = index + 1;
            final isSelected = pageNum == _currentPage;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(
                  '$pageNum',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : null,
                  ),
                ),
                selected: isSelected,
                onSelected: (_) => reloadHouses(page: pageNum),
              ),
            );
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasPriceFilter =
        _minPriceController.text.trim().isNotEmpty ||
        _maxPriceController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'الرئيسية - المنازل',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, size: 26),
            onPressed: () => reloadHouses(page: _currentPage),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: Row(
              children: [
                const Text(
                  'القسم:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedType,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'buy',
                        child: Text('بيع', style: TextStyle(fontSize: 16)),
                      ),
                      DropdownMenuItem(
                        value: 'rent',
                        child: Text('إيجار', style: TextStyle(fontSize: 16)),
                      ),
                    ],
                    onChanged: (val) {
                      if (val == null || val == _selectedType) return;
                      setState(() {
                        _selectedType = val;
                        _currentPage = 1;
                      });
                      reloadHouses(page: 1);
                    },
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(
                hintText: 'بحث بالاسم أو المنطقة في الشرح...',
                hintStyle: const TextStyle(fontSize: 15),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                prefixIcon: const Icon(Icons.search, size: 24),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_searchController.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 22),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          reloadHouses(query: '', page: 1);
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward, size: 24),
                      onPressed: () =>
                          reloadHouses(query: _searchController.text, page: 1),
                    ),
                  ],
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (val) => reloadHouses(query: val, page: 1),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minPriceController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(fontSize: 15),
                    decoration: InputDecoration(
                      labelText: 'السعر من',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => reloadHouses(page: 1),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _maxPriceController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(fontSize: 15),
                    decoration: InputDecoration(
                      labelText: 'السعر إلى',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => reloadHouses(page: 1),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  tooltip: 'تطبيق فلتر السعر',
                  icon: const Icon(Icons.filter_alt),
                  onPressed: () => reloadHouses(page: 1),
                ),
                if (hasPriceFilter)
                  IconButton(
                    tooltip: 'مسح السعر',
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () {
                      _minPriceController.clear();
                      _maxPriceController.clear();
                      setState(() {});
                      reloadHouses(minPrice: '', maxPrice: '', page: 1);
                    },
                  ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Text(
                      'خطأ: $_error',
                      style: const TextStyle(fontSize: 16),
                    ),
                  )
                : _houses.isEmpty
                ? const Center(
                    child: Text(
                      'لا توجد نتائج',
                      style: TextStyle(fontSize: 17),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 12),
                    itemCount: _houses.length,
                    itemBuilder: (context, index) {
                      final h = _houses[index];
                      return Card(
                        elevation: 3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        margin: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      h.ownerName.isEmpty
                                          ? 'بدون اسم'
                                          : h.ownerName,
                                      style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'نسخ التفاصيل والسعر',
                                    iconSize: 24,
                                    icon: const Icon(
                                      Icons.copy,
                                      color: Colors.teal,
                                    ),
                                    onPressed: () => _copyHouseDetails(h),
                                  ),
                                  IconButton(
                                    tooltip: 'تعديل',
                                    iconSize: 24,
                                    icon: const Icon(
                                      Icons.edit,
                                      color: Colors.blue,
                                    ),
                                    onPressed: () => _openEdit(h),
                                  ),
                                  IconButton(
                                    tooltip: 'حذف',
                                    iconSize: 24,
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                    ),
                                    onPressed: () => _confirmDelete(h),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'الهاتف: ${h.phone}',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'اتصال',
                                    constraints: const BoxConstraints(),
                                    padding: const EdgeInsets.all(6),
                                    icon: const Icon(
                                      Icons.call,
                                      color: Colors.green,
                                      size: 26,
                                    ),
                                    onPressed: () => _callPhone(h.phone),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'السعر: ${h.displayPrice(mode: _selectedType)}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'الشرح: ${h.description}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          _buildPaginationBar(),
        ],
      ),
    );
  }
}