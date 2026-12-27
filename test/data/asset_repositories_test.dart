import 'dart:async';
import 'dart:convert';

import 'package:asset_tree_copilot/data/assets/demo_asset_repository.dart';
import 'package:asset_tree_copilot/data/assets/remote_asset_repository.dart';
import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/asset_repository.dart';
import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('remoto', () {
    RemoteAssetRepository repository(MockClientHandler handler) =>
        RemoteAssetRepository(
          client: MockClient(handler),
          baseUrl: Uri.parse('https://api.example.com/v1/'),
          timeout: const Duration(milliseconds: 50),
        );

    http.Response json(Object? body) =>
        http.Response.bytes(utf8.encode(jsonEncode(body)), 200);

    Matcher failsWith(AssetDataFailure failure) => throwsA(
      isA<AssetDataException>().having((e) => e.failure, 'failure', failure),
    );

    test('monta a árvore com locais e ativos', () async {
      final paths = <String>[];
      final tree = await repository((request) async {
        paths.add(request.url.path);
        return request.url.path.endsWith('/locations')
            ? json([
                {'id': 'l', 'name': 'Produção', 'parentId': null},
              ])
            : json([
                {'id': 'm', 'name': 'Motor', 'locationId': 'l'},
                {
                  'id': 's',
                  'name': 'Sensor',
                  'parentId': 'm',
                  'sensorType': 'vibration',
                  'status': 'alert',
                },
                {
                  'id': 'n',
                  'name': 'Novo',
                  'sensorType': 'temperature',
                  'status': 'offline',
                },
              ]);
      }).tree('c1');

      expect(paths.toSet(), {
        '/v1/companies/c1/locations',
        '/v1/companies/c1/assets',
      });
      expect(tree.pathTo('s').map((node) => node.name), [
        'Produção',
        'Motor',
        'Sensor',
      ]);
      expect(tree.nodeById('m')!.kind, AssetKind.asset);
      expect(tree.nodeById('s')!.isCritical, isTrue);
      expect(tree.nodeById('n')!.sensorType, SensorType.other);
      expect(tree.nodeById('n')!.status, SensorStatus.other);
    });

    test('lista vazia não é erro', () async {
      expect(await repository((_) async => json([])).companies(), isEmpty);
    });

    test('status diferente de 200 é falha, não lista vazia', () {
      expect(
        repository((_) async => http.Response('erro', 500)).companies(),
        failsWith(AssetDataFailure.server),
      );
    });

    test('tempo esgotado é falha, não lista vazia', () {
      expect(
        repository((_) => Completer<http.Response>().future).companies(),
        failsWith(AssetDataFailure.timeout),
      );
    });

    test('falta de rede é falha', () {
      expect(
        repository((_) async => throw http.ClientException('x')).companies(),
        failsWith(AssetDataFailure.network),
      );
    });

    test('corpo inesperado é falha de dados', () async {
      final bodies = <http.Response>[
        http.Response('<html>', 200),
        json({'data': <Object?>[]}),
        json(['texto']),
        json([
          {'name': 'sem id'},
        ]),
        json([
          {'id': 1, 'name': 'id numérico'},
        ]),
      ];

      for (final body in bodies) {
        await expectLater(
          repository((_) async => body).companies(),
          failsWith(AssetDataFailure.invalidData),
        );
      }
    });
  });

  group('demonstração', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    final repository = DemoAssetRepository(rootBundle);

    test('todas as empresas carregam uma árvore com itens', () async {
      final companies = await repository.companies();

      expect(companies, hasLength(3));
      for (final company in companies) {
        expect((await repository.tree(company.id)).length, greaterThan(0));
      }
    });

    test('fábrica é consistente e tem sensores críticos', () async {
      final tree = await repository.tree('fabrica-aurora');

      expect(tree.issues, isEmpty);
      expect(
        [
          for (var i = 0; i < tree.length; i++) tree.nodeAt(i),
        ].where((node) => node.isCritical),
        isNotEmpty,
      );
    });

    test('moinho traz um órfão e um ciclo de propósito', () async {
      final tree = await repository.tree('moinho-exemplo');

      expect(tree.issues.map((issue) => issue.kind).toSet(), {
        TreeIssueKind.missingParent,
        TreeIssueKind.cycle,
      });
    });

    test('planta sintética tem o tamanho anunciado', () async {
      final tree = await repository.tree('synthetic');

      expect(tree.length, DemoAssetRepository.syntheticSize);
      expect(tree.issues, isEmpty);
    });
  });
}
