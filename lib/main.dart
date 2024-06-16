import 'package:flutter/material.dart';
import 'package:tractian_challenger_mobile/share/components/controller.dart';
import 'package:tractian_challenger_mobile/share/components/routes.dart';
import 'package:tractian_challenger_mobile/view/home_view.dart';

void main() async {
  Controller controller = Controller();
  await controller();

  runApp(MyApp(controller: controller));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.controller,
  });
  final Controller controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateRoute: (settings) => routes(settings, controller),
      title: 'Assets Managment',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        listTileTheme: const ListTileThemeData(
          horizontalTitleGap: 6,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color.fromRGBO(23, 25, 45, 1),
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
        ),
        // colorScheme: ColorScheme.fromSeed(
        //   seedColor: const Color.fromRGBO(23, 25, 45, 1),
        // ),
        useMaterial3: true,
      ),
      home: HomeView(),
    );
  }
}
