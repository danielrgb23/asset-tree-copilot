import 'package:tractian_challenger_mobile/core/dependency_injection/dependences/get_company_injection.dart';
import 'package:tractian_challenger_mobile/core/dependency_injection/dependences/has_connectivity_injection.dart';
import 'package:tractian_challenger_mobile/core/dependency_injection/dependences/http_connection_injection.dart';

class Injector {
  call() {
    HttpConnectionInjector()();
    HasConnectivityInjector()();
    GetCompanyInjection()();
  }
}
