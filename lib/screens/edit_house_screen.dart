import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/house.dart';
import '../services/houses_api_service.dart';

class EditHouseScreen extends StatefulWidget {
  final House house;

  const EditHouseScreen({super.key, required this.house});

  @override
  State<EditHouseScreen> createState() => _EditHouseScreenState();
}

class _EditHouseScreenState extends State<EditHouseScreen> {
  static const MethodChannel _dialerChannel = MethodChannel(
    'com.example.houses_app/dialer',
  );

  final _formKey = GlobalKey<FormState>();
  final _api = HousesApiService();

  late final TextEditingController _ownerCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _buyPriceCtrl;
  late final TextEditingController _rentPriceCtrl;
  late final TextEditingController _descCtrl;

  late bool _buy;
  late bool _rent;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _buy = widget.house.buy;
    _rent = widget.house.rent;
    _ownerCtrl = TextEditingController(text: widget.house.ownerName);
    _phoneCtrl = TextEditingController(text: widget.house.phone);
    _buyPriceCtrl = TextEditingController(
      text: _buy ? (widget.house.buyPrice ?? '') : '',
    );
    _rentPriceCtrl = TextEditingController(
      text: _rent ? (widget.house.rentPrice ?? '') : '',
    );
    _descCtrl = TextEditingController(text: widget.house.description);
  }

  @override
  void dispose() {
    _ownerCtrl.dispose();
    _phoneCtrl.dispose();
    _buyPriceCtrl.dispose();
    _rentPriceCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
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

  Future<void> _updateHouse() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_buy && !_rent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر بيع أو إيجار على الأقل')),
      );
      return;
    }

    setState(() => _saving = true);

    final String? buyPrice = _buy ? _buyPriceCtrl.text.trim() : null;
    final String? rentPrice = _rent ? _rentPriceCtrl.text.trim() : null;

    final updated = House(
      id: widget.house.id,
      ownerName: _ownerCtrl.text.trim(),
      phone: _formatPhoneForDial(_phoneCtrl.text),
      description: _descCtrl.text.trim(),
      buy: _buy,
      rent: _rent,
      buyPrice: buyPrice,
      rentPrice: rentPrice,
    );

    final ok = await _api.updateHouse(updated);

    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'تم تحديث البيانات بنجاح' : 'فشل تحديث البيانات'),
      ),
    );

    if (ok) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('تعديل بيت #${widget.house.id}')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _ownerCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم المالك (owner_name)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'اسم المالك مطلوب' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'رقم الهاتف (phone)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'رقم الهاتف مطلوب'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: () => _callPhone(_phoneCtrl.text),
                    icon: const Icon(Icons.call),
                    tooltip: 'اتصال',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: Theme.of(context).dividerColor),
                ),
                child: Column(
                  children: [
                    CheckboxListTile(
                      title: const Text('بيع (buy)'),
                      value: _buy,
                      onChanged: (val) {
                        final nextBuy = val ?? false;
                        setState(() {
                          _buy = nextBuy;
                          if (!_buy) {
                            _buyPriceCtrl.clear();
                          } else if (_buyPriceCtrl.text.trim().isEmpty &&
                              widget.house.buyPrice != null) {
                            _buyPriceCtrl.text = widget.house.buyPrice!;
                          }
                        });
                      },
                    ),
                    const Divider(height: 1),
                    CheckboxListTile(
                      title: const Text('إيجار (rent)'),
                      value: _rent,
                      onChanged: (val) {
                        final nextRent = val ?? false;
                        setState(() {
                          _rent = nextRent;
                          if (!_rent) {
                            _rentPriceCtrl.clear();
                          } else if (_rentPriceCtrl.text.trim().isEmpty &&
                              widget.house.rentPrice != null) {
                            _rentPriceCtrl.text = widget.house.rentPrice!;
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),
              if (_buy) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _buyPriceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'سعر البيع (buy_price)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (!_buy) return null;
                    if (v == null || v.trim().isEmpty) {
                      return 'سعر البيع مطلوب عند تفعيل البيع';
                    }
                    return null;
                  },
                ),
              ],
              if (_rent) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _rentPriceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'سعر الإيجار (rent_price)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (!_rent) return null;
                    if (v == null || v.trim().isEmpty) {
                      return 'سعر الإيجار مطلوب عند تفعيل الإيجار';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'الشرح / المنطقة (description)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _updateHouse,
                  icon: const Icon(Icons.check),
                  label: Text(_saving ? 'جاري التحديث...' : 'حفظ التعديلات'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}