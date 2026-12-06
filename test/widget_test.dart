import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meus_lugares/models/place.dart';
import 'package:meus_lugares/screens/home_screen.dart';


void main() {
  testWidgets(
    'Exibe mensagem quando não existem lugares',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            loadPlaces: () async => <Place>[],
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text('Meus Lugares'),
        findsOneWidget,
      );

      expect(
        find.text('Nenhum lugar cadastrado'),
        findsOneWidget,
      );

      expect(
        find.text('Novo lugar'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Exibe os lugares cadastrados',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            loadPlaces: () async => const [
              Place(
                id: 1,
                name: 'Praia de Ubatuba',
                category: 'Viagem',
                rating: 5,
              ),
            ],
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text('Praia de Ubatuba'),
        findsOneWidget,
      );

      expect(
        find.text('Viagem'),
        findsOneWidget,
      );

      expect(
        find.text('5/5'),
        findsOneWidget,
      );

      expect(
        find.text('Nenhum lugar cadastrado'),
        findsNothing,
      );
    },
  );
}