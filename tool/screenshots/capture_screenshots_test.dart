// Renders documentation screenshots from the real widget tree.
//
// Run from the repository root:
//   flutter test tool/screenshots/capture_screenshots_test.dart
//
// Images are written to docs/screenshots/ at 1080 x 2400 px.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:concretelab/app.dart';
import 'package:concretelab/data/app_repository.dart';
import 'package:concretelab/data/app_settings.dart';
import 'package:concretelab/data/demo_data.dart';
import 'package:concretelab/ui/widgets/design_card.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load(file));
    }
    await loader.load();
  }

  await load('Barlow', const [
    'assets/fonts/Barlow-Regular.ttf',
    'assets/fonts/Barlow-Medium.ttf',
    'assets/fonts/Barlow-SemiBold.ttf',
    'assets/fonts/Barlow-Bold.ttf',
    'assets/fonts/Barlow-ExtraBold.ttf',
  ]);
  await load('IBMPlexMono', const [
    'assets/fonts/IBMPlexMono-Regular.ttf',
    'assets/fonts/IBMPlexMono-Medium.ttf',
    'assets/fonts/IBMPlexMono-SemiBold.ttf',
  ]);

  final icons = _materialIconsFile();
  if (icons != null) {
    final loader = FontLoader('MaterialIcons');
    final bytes = await icons.readAsBytes();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
}

File? _materialIconsFile() {
  String path(String root) => [
        root,
        'bin',
        'cache',
        'artifacts',
        'material_fonts',
        'materialicons-regular.otf',
      ].join(Platform.pathSeparator);

  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null) {
    final candidate = File(path(flutterRoot));
    if (candidate.existsSync()) return candidate;
  }

  var directory = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++) {
    final candidate = File(path(directory.path));
    if (candidate.existsSync()) return candidate;
    directory = directory.parent;
  }
  return null;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String name,
) async {
  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('docs/screenshots/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('capture documentation screenshots', (tester) async {
    await tester.runAsync(_loadFonts);
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'theme_mode': 'light',
      'organisation_name': 'ConcreteLab',
      'prepared_by': 'A. Kulkarni',
    });

    final settings = await AppSettings.load();
    final repository = AppRepository.memory();
    await DemoData.seed(repository);

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: ConcreteLabApp(repository: repository, settings: settings),
      ),
    );
    await _settle(tester);

    await _capture(tester, boundaryKey, 'home');

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Projects'),
      ),
    );
    await _settle(tester);
    await _capture(tester, boundaryKey, 'projects');

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Library'),
      ),
    );
    await _settle(tester);
    await _capture(tester, boundaryKey, 'library');

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Home'),
      ),
    );
    await _settle(tester);

    await tester.tap(find.text('New mix design').first);
    await _settle(tester);
    await _capture(tester, boundaryKey, 'wizard');
    await tester.tap(find.byTooltip('Close'));
    await _settle(tester);
    await tester.tap(find.text('Discard'));
    await _settle(tester);

    final designCard = find.byType(DesignCard).first;
    await tester.ensureVisible(designCard);
    await _settle(tester);
    await tester.tap(designCard);
    await _settle(tester);
    await _capture(tester, boundaryKey, 'result');
  });
}
