import 'package:flutter/material.dart';

import '../models/house.dart';
import '../services/houses_api_service.dart';

class AddHouseScreen extends StatefulWidget {
  final VoidCallback? onHouseAdded;

  const AddHouseScreen({super.key, this.onHouseAdded});

  @override
  State<AddHouseScreen> createState() => _AddHouseScreenState();
}

class _AddHouseScreenState extends State<AddHouseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _api = HousesApiService();

  final _ownerCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _buyPriceCtrl = TextEditingController();
  final _rentPriceCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  bool _buy = true;
  bool _rent = false;
  bool _saving = false;

  @override
  void dispose() {
    _ownerCtrl.dispose();
    _phoneCtrl.dispose();
    _buyPriceCtrl.dispose();
    _rentPriceCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveNewHouse() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_buy && !_rent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لا يمكن إدخال البيت إذا لم يكن بيع أو إيجار'),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    final String? buyPrice = _buy ? _buyPriceCtrl.text.trim() : null;
    final String? rentPrice = _rent ? _rentPriceCtrl.text.trim() : null;

    final house = House(
      id: '',
      ownerName: _ownerCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      buy: _buy,
      rent: _rent,
      buyPrice: buyPrice,
      rentPrice: rentPrice,
    );

    final ok = await _api.addHouse(house);

    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'تمت إضافة البيت بنجاح' : 'فشلت إضافة البيت'),
      ),
    );

    if (ok) {
      _ownerCtrl.clear();
      _phoneCtrl.clear();
      _buyPriceCtrl.clear();
      _rentPriceCtrl.clear();
      _descCtrl.clear();
      setState(() {
        _buy = true;
        _rent = false;
      });
      widget.onHouseAdded?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إضافة بيت جديد')),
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
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'رقم الهاتف (phone)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'رقم الهاتف مطلوب' : null,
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
                  onPressed: _saving ? null : _saveNewHouse,
                  icon: const Icon(Icons.save),
                  label: Text(_saving ? 'جاري الحفظ...' : 'حفظ البيت'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}