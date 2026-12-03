import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:notes_app/main.dart';

Finder deleteButtonFor(String text) => find.descendant(
  of: find.widgetWithText(ListTile, text),
  matching: find.byIcon(Icons.delete_outline),
);

http.Response sampleNotes() => http.Response(
  '[{"id":1,"text":"First note"},{"id":2,"text":"Second note"}]',
  200,
  headers: {'content-type': 'application/json'},
);

void main() {
  testWidgets('adds and deletes a note while keeping other notes', (
    tester,
  ) async {
    final client = MockClient((request) async {
      switch ((request.method, request.url.path)) {
        case ('GET', '/notes'):
          return sampleNotes();
        case ('POST', '/notes'):
          expect(jsonDecode(request.body), {'text': 'New note'});
          return http.Response(
            '{"id":3,"text":"New note"}',
            201,
            headers: {'content-type': 'application/json'},
          );
        case ('DELETE', '/notes/3'):
          return http.Response('', 204);
      }
      fail('Unexpected request ${request.method} ${request.url.path}');
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(const NotesApp());
      await tester.pumpAndSettle();
      expect(find.text('First note'), findsOneWidget);
      expect(find.text('Second note'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'New note');
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'New note'), findsOneWidget);

      await tester.tap(deleteButtonFor('New note'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'New note'), findsNothing);
      expect(find.text('First note'), findsOneWidget);
      expect(find.text('Second note'), findsOneWidget);
    }, () => client);
  });

  testWidgets('keeps a note after a failed delete and allows retry', (
    tester,
  ) async {
    var deleteAttempts = 0;
    final client = MockClient((request) async {
      switch ((request.method, request.url.path)) {
        case ('GET', '/notes'):
          return sampleNotes();
        case ('DELETE', '/notes/1'):
          deleteAttempts++;
          return http.Response('', deleteAttempts == 1 ? 500 : 204);
      }
      fail('Unexpected request ${request.method} ${request.url.path}');
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(const NotesApp());
      await tester.pumpAndSettle();

      await tester.tap(deleteButtonFor('First note'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('First note'), findsOneWidget);

      await tester.tap(deleteButtonFor('First note'));
      await tester.pumpAndSettle();
      expect(deleteAttempts, 2);
      expect(find.text('First note'), findsNothing);
      expect(find.text('Second note'), findsOneWidget);
    }, () => client);
  });
}
