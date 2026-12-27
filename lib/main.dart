import 'package:asset_tree_copilot/app/app.dart';
import 'package:asset_tree_copilot/app/app_config.dart';
import 'package:asset_tree_copilot/app/app_dependencies.dart';
import 'package:flutter/widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    AssetTreeApp(
      dependencies: AppDependencies.fromConfig(AppConfig.fromEnvironment),
    ),
  );
}
