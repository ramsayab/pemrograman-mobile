import 'package:flutter_test/flutter_test.dart';
import 'package:tabungku/data/cache_store.dart';
import 'package:tabungku/main.dart';
import 'package:tabungku/state/sesi.dart';

void main() {
  testWidgets('halaman awal menampilkan form masuk dan tautan daftar', (
    tester,
  ) async {
    cacheStore = MemoryCacheStore();
    pengguna.value = null;
    await tester.pumpWidget(const TabungKuApp());
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke TabungKu'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Belum punya akun? Daftar'), findsOneWidget);
    expect(find.text('Status server'), findsOneWidget);
  });
}
