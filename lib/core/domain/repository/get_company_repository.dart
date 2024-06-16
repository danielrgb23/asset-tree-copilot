import 'package:tractian_challenger_mobile/core/domain/entities/get_company_entity/company_entity_model.dart';

abstract class GetCompanyRepository {
  Future<List<CompanyEntityModel>> call();
}