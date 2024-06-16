import 'package:tractian_challenger_mobile/core/models/company_entity_model.dart';
import 'package:tractian_challenger_mobile/core/models/company_list_model.dart';

import '../../../../core/constants/constants.dart';
import 'package:tractian_challenger_mobile/core/models/company_model.dart';
import 'package:tractian_challenger_mobile/share/base/data_source/data_source.dart';
import 'package:tractian_challenger_mobile/share/boundaries/http_connection/http_facade.dart';

class GetCompanyDataSource implements DataSource {
  final HttpFacade httpFacade;

  GetCompanyDataSource(this.httpFacade);

  @override
  Future<dynamic> call(
      {FromJson? fromJson, Map<String, dynamic>? param, dynamic data}) async {
    const method = HttpMethod.get;

    String endPoint = "$apiUrl/companies";

    final response = await httpFacade(method, endPoint, data: param);

    // print("TESTEEE ${response['data']}");

    var getCompanyModel = CompanyListModel.fromJson(response);

    final getCompanyData = getCompanyModel.data
        .map((data) => CompanyEntityModel(id: data.id, name: data.name))
        .toList();

    return getCompanyData;
  }
}
