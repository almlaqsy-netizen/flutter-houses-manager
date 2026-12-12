import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/house.dart';

class PagedHousesResult {
  final List<House> houses;
  final int page;
  final int totalPages;
  final int totalItems;

  const PagedHousesResult({
    required this.houses,
    required this.page,
    required this.totalPages,
    required this.totalItems,
  });
}

class HousesApiService {
  // ضع رابط Web App الخاص بك هنا
  static const String baseUrl =
      'https://script.google.com/macros/s/AKfycbxx7XVzghToQIkSpj49ngKHBKCLtmGGic6WEXCaGr4opsBmTGhoUjGfEhC8Zph41z_2fg/exec';

  Future<PagedHousesResult> getHousesPage({
    required String type,
    int page = 1,
    int pageSize = 5,
    String? query,
    String? minPrice,
    String? maxPrice,
  }) async {
    final params = <String, String>{
      'type': type,
      'page': page.toString(),
      'pageSize': pageSize.toString(),
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (minPrice != null && minPrice.trim().isNotEmpty)
        'minPrice': minPrice.trim(),
      if (maxPrice != null && maxPrice.trim().isNotEmpty)
        'maxPrice': maxPrice.trim(),
    };

    final uri = Uri.parse(baseUrl).replace(queryParameters: params);
    final res = await http.get(uri);

    if (res.statusCode != 200) {
      throw Exception('فشل الاتصال بالخادم (${res.statusCode})');
    }

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    if (decoded['status'] != 'success') {
      throw Exception(decoded['message'] ?? 'حدث خطأ أثناء جلب البيانات');
    }

    final rawList = (decoded['data'] as List<dynamic>? ?? []);
    final houses = rawList
        .map((e) => House.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return PagedHousesResult(
      houses: houses,
      page: (decoded['page'] as num?)?.toInt() ?? page,
      totalPages: (decoded['totalPages'] as num?)?.toInt() ?? 1,
      totalItems: (decoded['totalItems'] as num?)?.toInt() ?? houses.length,
    );
  }

  Future<bool> _postAction(
    Map<String, dynamic> payload,
    String expectedStatus,
  ) async {
    var res = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (res.statusCode == 302 ||
        res.statusCode == 301 ||
        res.statusCode == 307 ||
        res.statusCode == 308) {
      final location = res.headers['location'];
      if (location != null && location.isNotEmpty) {
        res = await http.get(Uri.parse(location));
      }
    }

    if (res.statusCode != 200) return false;
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return decoded['status'] == expectedStatus;
  }

  Future<bool> addHouse(House house) async {
    return _postAction({'action': 'create', ...house.toJson()}, 'created');
  }

  Future<bool> updateHouse(House house) async {
    return _postAction({'action': 'update', ...house.toJson()}, 'updated');
  }

  Future<bool> deleteHouse(String id) async {
    return _postAction({'action': 'delete', 'id': id}, 'deleted');
  }
}
