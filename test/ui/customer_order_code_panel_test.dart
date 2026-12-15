import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:meatshop_mobile/data/repositories/order_repository.dart';
import 'package:meatshop_mobile/data/repositories/delivery_repository.dart';
import 'package:meatshop_mobile/models/order_model.dart';
import 'package:meatshop_mobile/ui/widgets/customer_order_code_panel.dart';

class Orders extends Fake implements OrderRepository {
  String status = 'OUT_FOR_DELIVERY';
  String? code = '123456';
  bool fail = false;

  @override
  Future<OrderModel> get(String id) async {
    if (fail) throw Exception('offline');
    return OrderModel.fromApi({
      'id': 1089,
      'status': status,
      'delivery_type': 'DELIVERY',
      'delivery_code': code,
    });
  }
}

class Deliveries extends Fake implements DeliveryRepository {
  int calls = 0;

  @override
  Future<String> regenerateCode(int orderId, {required bool pickup}) async {
    expect(orderId, 1089);
    expect(pickup, false);
    calls++;
    return '654321';
  }
}

void main() {
  late Orders orders;
  late Deliveries deliveries;

  setUp(() {
    orders = Orders();
    deliveries = Deliveries();
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<OrderRepository>.value(value: orders),
          Provider<DeliveryRepository>.value(value: deliveries),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => CustomerOrderCodePanel.open(context, '1089'),
                child: const Text('Abrir código'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir código'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'opens the authorized code without navigating to a map or regenerating it',
    (tester) async {
      await open(tester);
      expect(find.text('123456'), findsOneWidget);
      expect(find.textContaining('somente depois de receber'), findsOneWidget);
      expect(deliveries.calls, 0);
    },
  );

  testWidgets('generates a missing customer code using the delivery API', (
    tester,
  ) async {
    orders.code = null;
    await open(tester);
    await tester.tap(find.text('Gerar código'));
    await tester.pumpAndSettle();
    expect(find.text('654321'), findsOneWidget);
    expect(deliveries.calls, 1);
  });

  testWidgets('does not expose or regenerate a code for a finished order', (
    tester,
  ) async {
    orders.status = 'DELIVERED';
    await open(tester);
    expect(find.text('123456'), findsNothing);
    expect(find.text('Gerar código'), findsNothing);
    expect(find.textContaining('situação atual'), findsOneWidget);
  });

  testWidgets('shows an error and recovers on retry', (tester) async {
    orders.fail = true;
    await open(tester);
    expect(find.text('Não deu pra carregar o código'), findsOneWidget);
    expect(find.text('123456'), findsNothing);

    orders.fail = false;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('123456'), findsOneWidget);
    expect(deliveries.calls, 0);
  });
}
