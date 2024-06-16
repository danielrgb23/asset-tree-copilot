import 'package:tractian_challenger_mobile/core/domain/entities/get_company_entity/company_entity_model.dart';
import 'package:tractian_challenger_mobile/core/data/models/get_company_model/company_model.dart';
import 'package:tractian_challenger_mobile/core/domain/entities/get_company_entity/company_type_model.dart';
import 'package:tractian_challenger_mobile/share/base/models/base_model.dart';

class CompanyListModel extends CompanyTypeModel implements Model {
  CompanyListModel(
    final List<CompanyEntityModel> data,
  ) : super(data);

  @override
  Map<String, dynamic> toMap() {
    return {
      'data': data.map((date) => CompanyModel.copy(date).toMap()).toList()
    };
  }

  @override
  factory CompanyListModel.fromJson(List<dynamic> json) {
    final data = json;

    final dataList = data.cast<Map<String, dynamic>>();

    return CompanyListModel(
      dataList.map((dataJson) => CompanyModel.fromJson(dataJson)).toList(),
    );
  }

  factory CompanyListModel.copy(CompanyTypeModel scheduleType) {
    return CompanyListModel(
      scheduleType.data,
    );
  }
}
