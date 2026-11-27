import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_admin_app/main.dart';

void main() {
  testWidgets('App basic smoke test', (WidgetTester tester) async {
    expect(const NTTFBookSphereAdminApp(), isNotNull);
  });
}
