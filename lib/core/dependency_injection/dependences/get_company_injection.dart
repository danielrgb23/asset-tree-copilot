import 'package:get_it/get_it.dart';
import 'package:tractian_challenger_mobile/core/controllers/get_company_controller.dart';
import 'package:tractian_challenger_mobile/core/data/data_source/get_company_data_source.dart';
import 'package:tractian_challenger_mobile/core/data/repository/get_company_repository_impl.dart';
import 'package:tractian_challenger_mobile/core/domain/repository/get_company_repository.dart';
import 'package:tractian_challenger_mobile/core/domain/usecases/get_company_usecase.dart';
import 'package:tractian_challenger_mobile/share/boundaries/http_connection/http_facade.dart';

class GetCompanyInjection {
  final getIT = GetIt.I;
  call() {
    GetIt.I
        .registerLazySingleton<GetCompanyController>(() => GetCompanyController(
              getIT<GetCompanyUsecase>(),
            ));
    GetIt.I.registerFactory<GetCompanyUsecase>(() => GetCompanyUsecaseImpl(
          GetIt.I<GetCompanyRepository>(),
        ));
    GetIt.I
        .registerFactory<GetCompanyRepository>(() => GetCompanyRepositoryImpl(
              GetIt.I<GetCompanyDataSource>(),
            ));
    GetIt.I.registerFactory<GetCompanyDataSource>(() => GetCompanyDataSource(
          GetIt.I<HttpFacade>(),
        ));
  }
}
