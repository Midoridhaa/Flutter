import 'package:flutterflow_ai/flutterflow_ai.dart';
import 'package:test/test.dart';

import '../dsl/create.dart' as starter;
import '../dsl/edit.dart' as marketing_edit;

void main() {
  test('starter DSL app compiles', () {
    final app = buildApp(starter.buildStarterCreateFlow);
    final project = compileApp(app).project;

    final starterPage = findPage(project, name: 'StarterPage');
    expect(starterPage, isNotNull);
    expect(starterPage!.node.type, FFWidgetType.Scaffold);
  });

  test('marketing API integrations declare page and endpoints', () {
    final app = buildApp(marketing_edit.buildMarketingApiIntegrations);
    final project = compileApp(app).project;

    expect(findPage(project, name: 'MarketingAPIs'), isNotNull);

    final endpointNames =
        project.backend.apiConfig.endpoints
            .map((endpoint) => endpoint.identifier.name)
            .toSet();
    expect(
      endpointNames,
      containsAll(['GetVisitorIpInfo', 'GenerateCampaignQr']),
    );

    final locationEndpoint = project.backend.apiConfig.endpoints.singleWhere(
      (endpoint) => endpoint.identifier.name == 'GetVisitorIpInfo',
    );
    expect(locationEndpoint.url, 'https://ipinfo.io/json');

    final customFunctions =
        project.customCode.customFunctions
            .map(
              (function) => MapEntry(function.identifier.name, function.code),
            )
            .toList();
    expect(
      customFunctions,
      contains(
        predicate<MapEntry<String, String>>(
          (entry) =>
              entry.key == 'buildCampaignQrUrl' &&
              entry.value.contains('campaignUrl?.trim()'),
        ),
      ),
    );
    expect(
      customFunctions,
      contains(
        predicate<MapEntry<String, String>>(
          (entry) =>
              entry.key == 'buildAudienceSuggestion' &&
              entry.value.contains('city?.trim()') &&
              entry.value.contains('countryName?.trim()'),
        ),
      ),
    );
  });
}
