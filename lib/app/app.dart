import 'package:asset_tree_copilot/app/app_dependencies.dart';
import 'package:asset_tree_copilot/app/app_theme.dart';
import 'package:asset_tree_copilot/presentation/companies/companies_page.dart';
import 'package:material_ui/material_ui.dart';

class AssetTreeApp extends StatelessWidget {
  const AssetTreeApp({required this.dependencies, super.key});

  static const String title = 'Asset Tree Copilot';

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: title,
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(Brightness.light),
    darkTheme: buildAppTheme(Brightness.dark),
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: CompaniesPage(
      title: title,
      repository: dependencies.repository,
      assistant: dependencies.assistant,
    ),
  );
}
