import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

Future<Map<String, dynamic>> jalankanGraphql(
  String query, {
  Map<String, dynamic> variables = const {},
  http.Client? client,
}) async {
  final c = client ?? http.Client();
  try {
    final response = await c
        .post(
          Uri.parse('$apiUrl/graphql'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'query': query, 'variables': variables}),
        )
        .timeout(batasWaktu);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final errors = body['errors'];
    if (response.statusCode != 200 || errors is List) {
      final message = errors is List && errors.isNotEmpty
          ? (errors.first as Map<String, dynamic>)['message']
          : 'Server membalas kode ${response.statusCode}';
      throw Exception(message);
    }
    return body['data'] as Map<String, dynamic>;
  } finally {
    if (client == null) c.close();
  }
}

Future<List<Map<String, dynamic>>> ambilCatatan() async {
  final data = await jalankanGraphql('''
    query {
      semuaCatatan { id isi dibuatPada }
    }
  ''');
  return (data['semuaCatatan'] as List).cast<Map<String, dynamic>>();
}

Future<void> tambahCatatan(String isi) async {
  await jalankanGraphql(
    r'''
      mutation TambahCatatan($isi: String!) {
        tambahCatatan(isi: $isi) { id isi dibuatPada }
      }
    ''',
    variables: {'isi': isi},
  );
}
