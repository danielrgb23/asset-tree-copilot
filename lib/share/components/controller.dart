import 'package:flutter/foundation.dart';
import 'package:tractian_challenger_mobile/core/dependency_injection/injection.dart';

class Controller with ChangeNotifier {
  Controller();

  void loadDependencyInjection() {
    Injector()();
  }

  call() async {
    loadDependencyInjection();
  }
}
