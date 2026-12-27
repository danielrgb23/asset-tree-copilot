// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:asset_tree_copilot/app/app.dart';
import 'package:asset_tree_copilot/app/app_config.dart';
import 'package:asset_tree_copilot/app/app_dependencies.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    final root = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    for (final (family, file) in [('Roboto', 'Roboto-Regular.ttf'), ('MaterialIcons', 'MaterialIcons-Regular.otf')]) {
      final bytes = File('$root/$file').readAsBytesSync();
      final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
  });

  for (final (name, size, dark) in [('narrow', const Size(390, 780), false), ('wide', const Size(1200, 760), true)]) {
    testWidgets(name, (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final key = GlobalKey();
      Future<void> shot(String step) async {
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          print('SHOT $name-$step ${base64Encode(data!.buffer.asUint8List())}');
        });
      }

      await tester.pumpWidget(RepaintBoundary(key: key, child: AssetTreeApp(dependencies: AppDependencies.fromConfig(const AppConfig()))));
      Future<void> loadAssets() async {
        for (var i = 0; i < 5; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
          await tester.pump();
        }
      }

      await loadAssets();
      await shot('1home');
      await tester.tap(find.text('Fábrica Aurora'));
      await tester.pump();
      await loadAssets();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Crítico'));
      await shot('2critical');
      if (name == 'narrow') await tester.tap(find.text('Perguntar ao copiloto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quais motores estão críticos?'));
      await shot('3copilot');
      await tester.tap(find.widgetWithText(ListTile, 'Vibração do Mancal E1'));
      await shot('4reveal');
    });
  }
}
