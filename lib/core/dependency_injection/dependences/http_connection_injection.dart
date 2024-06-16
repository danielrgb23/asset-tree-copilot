import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:tractian_challenger_mobile/share/boundaries/http_connection/http_facade.dart';
import 'package:tractian_challenger_mobile/share/boundaries/http_connection/http_facade_impl.dart';
import 'package:tractian_challenger_mobile/share/boundaries/http_domain/domain.dart';

class HttpConnectionInjector {
  call() {
    GetIt.I.registerFactory<Dio>(() => Dio());

    GetIt.I.registerFactory<Domain>(() => Domain());

    GetIt.I.registerFactory<HttpFacade>(
      () => HttpFacadeImpl(
        GetIt.I<Dio>(),
      ),
    );
  }
}
