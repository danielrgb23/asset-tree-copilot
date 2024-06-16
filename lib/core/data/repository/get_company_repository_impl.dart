import 'package:tractian_challenger_mobile/core/models/company_entity_model.dart';
import 'package:tractian_challenger_mobile/core/models/company_model.dart';
import 'package:tractian_challenger_mobile/share/base/data_source/data_source.dart';
import 'package:tractian_challenger_mobile/core/domain/repository/get_company_repository.dart';

class GetCompanyRepositoryImpl implements GetCompanyRepository {
  final DataSource dataSource;

  GetCompanyRepositoryImpl(this.dataSource);

  @override
  Future<List<CompanyEntityModel>> call() async {
    return await dataSource(
        fromJson: (json) => CompanyModel.fromMap(json));
  }
}