import 'package:flutter_test/flutter_test.dart';
import 'package:kikos_frontend/core/api_client.dart';
import 'package:kikos_frontend/main.dart';

void main() {
  testWidgets('Muestra el login principal de Kiko\'s', (tester) async {
    await tester.pumpWidget(KikosApp(api: ApiClient(baseUrl: 'http://localhost:3000/api')));
    expect(find.text('¡BIENVENIDO!'), findsOneWidget);
    expect(find.text('Iniciar Sesión'), findsOneWidget);
  });
}
