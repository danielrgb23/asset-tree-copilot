import 'package:flutter/material.dart';
import 'package:tractian_challenger_mobile/core/models/company_entity_model.dart';
import 'package:tractian_challenger_mobile/core/models/company_model.dart';
import 'package:tractian_challenger_mobile/core/domain/usecases/get_company_usecase.dart';

class GetCompanyController {
  final GetCompanyUsecase getCompanyUsecase;

  final companyGetListenable = ValueNotifier<List<CompanyEntityModel>>([]);
  List<CompanyEntityModel> _items = [];

  GetCompanyController(this.getCompanyUsecase);

  Future<void> call() async {
    try {
      final useCase = await getCompanyUsecase();

      _items = useCase
          .map((data) => CompanyEntityModel(id: data.id, name: data.name))
          .toList();

      companyGetListenable.value = useCase;
    } catch (error) {
      Exception("Error");
    }
  }

  List<CompanyEntityModel> get items => _items;
}
