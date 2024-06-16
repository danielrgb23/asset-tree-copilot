import 'package:flutter/material.dart';
import 'package:tractian_challenger_mobile/share/components/controller.dart';
import 'package:tractian_challenger_mobile/share/components/unknow_view.dart';
import 'package:tractian_challenger_mobile/view/home_view.dart';

Widget initialPage(RouteSettings routeSettings, Controller controller) {
  Widget initialPage = HomeView();

  return initialPage;
}

Route<dynamic> routes(RouteSettings routeSettings, Controller controller) {
  Widget page = getPage(routeSettings, controller);
  switch (routeSettings.name) {
    default:
      return MaterialPageRoute(
          settings: routeSettings,
          builder: (BuildContext context) {
            return page;
          });
  }
}

Widget getPage(RouteSettings routeSettings, Controller controller) {
  switch (routeSettings.name) {
    case '/':
      return initialPage(routeSettings, controller);
    case HomeView.routeName:
      return HomeView();

    default:
      return const AppUnknowView();
  }
}
