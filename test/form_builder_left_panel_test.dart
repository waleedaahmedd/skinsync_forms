import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';

Widget _wrapBuilder(Widget child) {
  return ScreenUtilPlusInit(
    designSize: const Size(1440, 960),
    builder: (_, _) => MaterialApp(home: child),
  );
}

void main() {
  FormDefinitionModel sampleForm() {
    return const FormDefinitionModel(
      id: 1,
      name: 'Sample Clinic Form',
      mainType: FormMainType.consent,
      category: FormCategory.treatmentConsent,
      categoryKey: 'clinic_to_patient',
      version: 'v1.0',
      sections: <FormSectionModel>[
        FormSectionModel(
          id: 'sec_1',
          title: 'Section 1',
          fields: <FormDynamicFieldModel>[],
        ),
      ],
    );
  }

  testWidgets(
    'Left Widget Library panel wraps all category and widget titles/subtitles without ellipsis truncation or overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrapBuilder(
          SkinSyncFormBuilder(
            initialDefinition: sampleForm(),
            onSaveDraft: (_) {},
            onPublish: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ensure every category is expanded so all 31 widget blueprints are rendered.
      final expandAll = find.text('Expand All');
      if (expandAll.evaluate().isNotEmpty) {
        await tester.tap(expandAll);
        await tester.pumpAndSettle();
      }
      expect(find.text('Collapse All'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final paletteScrollState = tester.state<ScrollableState>(
        find
            .ancestor(
              of: find.text(FormWidgetLibraryCategory.basic.title),
              matching: find.byType(Scrollable),
            )
            .first,
      );

      final seenCategoryTitles = <String>{};
      final seenWidgetTitles = <String>{};

      Future<void> inspectVisibleTexts() async {
        for (final category in FormWidgetLibraryCategory.values) {
          final titleFinder = find.text(category.title);
          if (titleFinder.evaluate().isNotEmpty) {
            seenCategoryTitles.add(category.title);
            final titleWidget = tester.widget<Text>(titleFinder.first);
            expect(titleWidget.maxLines, isNull);
            expect(titleWidget.overflow, isNot(TextOverflow.ellipsis));

            final subtitleFinder = find.text(category.subtitle);
            if (subtitleFinder.evaluate().isNotEmpty) {
              final subtitleWidget = tester.widget<Text>(subtitleFinder.first);
              expect(subtitleWidget.maxLines, isNull);
              expect(subtitleWidget.overflow, isNot(TextOverflow.ellipsis));
            }
          }
        }

        for (final bp in FormWidgetLibraryCatalog.allWidgets) {
          final titleFinder = find.text(bp.title);
          if (titleFinder.evaluate().isNotEmpty) {
            seenWidgetTitles.add(bp.title);
            final titleWidget = tester.widget<Text>(titleFinder.first);
            expect(titleWidget.maxLines, isNull);
            expect(titleWidget.overflow, isNot(TextOverflow.ellipsis));

            final subtitleFinder = find.text(bp.subtitle);
            if (subtitleFinder.evaluate().isNotEmpty) {
              final subtitleWidget = tester.widget<Text>(subtitleFinder.first);
              expect(subtitleWidget.maxLines, isNull);
              expect(subtitleWidget.overflow, isNot(TextOverflow.ellipsis));
            }
          }
        }
      }

      // Sweep the entire left palette list top-to-bottom, re-reading
      // maxScrollExtent on each step since ListView computes it lazily.
      await inspectVisibleTexts();
      double offset = 0;
      for (int step = 0; step < 50; step++) {
        final currentMax = paletteScrollState.position.maxScrollExtent;
        if (offset >= currentMax) {
          break;
        }
        offset = (offset + 250).clamp(0.0, currentMax);
        paletteScrollState.position.jumpTo(offset);
        await tester.pump();
        expect(tester.takeException(), isNull);
        await inspectVisibleTexts();
      }

      expect(
        seenCategoryTitles.length,
        FormWidgetLibraryCategory.values.length,
      );
      expect(
        seenWidgetTitles.length,
        FormWidgetLibraryCatalog.allWidgets.length,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Left Widget Library panel renders cleanly without overflow on compact desktop width',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1100, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrapBuilder(
          SkinSyncFormBuilder(
            initialDefinition: sampleForm(),
            onSaveDraft: (_) {},
            onPublish: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final paletteScrollState = tester.state<ScrollableState>(
        find
            .ancestor(
              of: find.text(FormWidgetLibraryCategory.basic.title),
              matching: find.byType(Scrollable),
            )
            .first,
      );

      double offset = 0;
      for (int step = 0; step < 50; step++) {
        final currentMax = paletteScrollState.position.maxScrollExtent;
        if (offset >= currentMax) {
          break;
        }
        offset = (offset + 250).clamp(0.0, currentMax);
        paletteScrollState.position.jumpTo(offset);
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Searching "table" surfaces the dedicated Tables & Breakdowns category and all table widgets',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrapBuilder(
          SkinSyncFormBuilder(
            initialDefinition: sampleForm(),
            onSaveDraft: (_) {},
            onPublish: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'table');
      await tester.pumpAndSettle();

      expect(find.text(FormWidgetLibraryCategory.tables.title), findsOneWidget);
      expect(
        find.text('Structured Data Table (Invoice / Manifest)'),
        findsOneWidget,
      );
      expect(
        find.text('Payment Authorization Breakdown (Direct Charge)'),
        findsOneWidget,
      );
      expect(
        find.text('Payment Authorization Breakdown (Hold Mode)'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
