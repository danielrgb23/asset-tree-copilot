import 'dart:convert';

import 'package:tractian_challenger_mobile/core/domain/entities/get_company_entity/company_entity_model.dart';
import 'package:tractian_challenger_mobile/share/base/models/base_model.dart';

class CompanyModel extends CompanyEntityModel implements Model {
  CompanyModel(final String id, final String name) : super(id: id, name: name);

  factory CompanyModel.copy(CompanyEntityModel company_entity_model) {
    return CompanyModel(
      company_entity_model.id,
      company_entity_model.name,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
    };
  }

  factory CompanyModel.fromMap(Map<String, dynamic> map) {
    return CompanyModel(
      map['id'] as String,
      map['name'] as String,
    );
  }

  String toJson() => json.encode(toMap());

  factory CompanyModel.fromJson(Map<String, dynamic> json) {
    return CompanyModel(
      json['id'] ?? '',
      json['name'] ?? '',
    );
  }
}
