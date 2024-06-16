import 'package:tractian_challenger_mobile/core/domain/entities/get_company_entity/company_entity_model.dart';
import 'package:tractian_challenger_mobile/core/domain/repository/get_company_repository.dart';

abstract class GetCompanyUsecase {
  Future<List<CompanyEntityModel>> call();
}

class GetCompanyUsecaseImpl implements GetCompanyUsecase {
  final GetCompanyRepository repository;

  GetCompanyUsecaseImpl(this.repository);

  @override
  Future<List<CompanyEntityModel>> call() async {
    return await repository();
  }
}