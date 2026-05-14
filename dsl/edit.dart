library;

import 'dart:io';

import 'package:flutterflow_ai/flutterflow_ai.dart';

Future<void> main(List<String> args) async {
  final options = _parseCliOptions(args);
  try {
    await flutterFlowAI(
      buildStarterEditFlow,
      apiKey: options.apiKey,
      baseUrl: options.baseUrl,
      projectName: options.projectName,
      projectId: options.projectId,
      findOrCreate: options.findOrCreate,
      allowNewProject: options.allowNewProject,
      dryRun: options.dryRun,
      commitMessage: options.commitMessage,
    );
  } catch (error) {
    stderr.writeln('Error: ${formatFlutterFlowAIError(error)}');
    exit(1);
  }
}

final class _CliOptions {
  const _CliOptions({
    this.apiKey,
    this.baseUrl,
    this.projectName,
    this.projectId,
    this.findOrCreate = false,
    this.allowNewProject = false,
    this.dryRun = false,
    this.commitMessage,
  });

  final String? apiKey;
  final String? baseUrl;
  final String? projectName;
  final String? projectId;
  final bool findOrCreate;
  final bool allowNewProject;
  final bool dryRun;
  final String? commitMessage;
}

_CliOptions _parseCliOptions(List<String> args) {
  String? apiKey;
  String? baseUrl;
  String? projectName;
  String? projectId;
  String? commitMessage;
  var findOrCreate = false;
  var allowNewProject = false;
  var dryRun = false;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    switch (arg) {
      case '--help':
      case '-h':
        _printUsage();
        exit(0);
      case '--api-key':
        apiKey = _requireValue(args, ++i, '--api-key');
      case '--base-url':
        baseUrl = _requireValue(args, ++i, '--base-url');
      case '--project-name':
        projectName = _requireValue(args, ++i, '--project-name');
      case '--project-id':
        projectId = _requireValue(args, ++i, '--project-id');
      case '--commit-message':
        commitMessage = _requireValue(args, ++i, '--commit-message');
      case '--find-or-create':
        findOrCreate = true;
      case '--allow-new-project':
        allowNewProject = true;
      case '--dry-run':
        dryRun = true;
      default:
        stderr.writeln('Unknown option: $arg');
        _printUsage();
        exit(64);
    }
  }

  return _CliOptions(
    apiKey: apiKey,
    baseUrl: baseUrl,
    projectName: projectName,
    projectId: projectId,
    findOrCreate: findOrCreate,
    allowNewProject: allowNewProject,
    dryRun: dryRun,
    commitMessage: commitMessage,
  );
}

String _requireValue(List<String> args, int index, String flag) {
  if (index >= args.length) {
    stderr.writeln('Missing value for $flag.');
    _printUsage();
    exit(64);
  }
  return args[index];
}

void _printUsage() {
  stdout.writeln('''
Run the starter FlutterFlow AI edit flow.

Usage:
  dart run dsl/edit.dart [options]

Options:
  --api-key <key>           FlutterFlow API key. Defaults to FF_API_KEY.
  --base-url <url>          Override the FlutterFlow API base URL.
  --project-name <name>     Create a new project with this name.
  --project-id <id>         Push into an existing project by ID.
  --find-or-create          Retry by reusing a same-name project before creating.
  --allow-new-project       Bypass the workspace binding guard and create a different project.
  --commit-message <text>   Commit message for the push.
  --dry-run                 Compile and validate without pushing.
  --help, -h                Show this help.
''');
}

void buildStarterEditFlow(App app) {
  final resources = _declareMarketingApiResources(
    app,
    declareCustomFunctions: false,
  );
  _updateMarketingCustomFunctions(app);
  _ensureMarketingApiPage(app, resources);
  _updateExistingMarketingApiPage(app, resources);
  addMarketingApiDashboardLink(app);
  _removeLegacyMarketingApiArtifacts(app);
}

void buildMarketingApiIntegrations(App app) {
  final resources = _declareMarketingApiResources(app);
  _ensureMarketingApiPage(app, resources);
}

const _buildCampaignQrUrlCode = r'''
final trimmedUrl = campaignUrl?.trim() ?? '';
final safeUrl =
    trimmedUrl.isEmpty
        ? 'https://smartnexus-marketing.web.app/campaign/demo'
        : trimmedUrl;
return 'https://api.qrserver.com/v1/create-qr-code/?size=180x180&data=${Uri.encodeComponent(safeUrl)}';
''';

const _buildAudienceSuggestionCode = r'''
final safeCity = city?.trim() ?? '';
final safeCountry = countryName?.trim() ?? '';
final parts = <String>[
  if (safeCity.isNotEmpty) safeCity,
  if (safeCountry.isNotEmpty) safeCountry,
];
final area = parts.isEmpty ? 'ta zone locale' : parts.join(', ');
return 'Audience prioritaire: $area. Lance une campagne locale et compare les leads generes par canal.';
''';

final class _MarketingApiResources {
  const _MarketingApiResources({
    required this.getVisitorIpInfo,
    required this.generateCampaignQr,
    required this.buildQrUrl,
    required this.buildAudienceSuggestion,
  });

  final Endpoint getVisitorIpInfo;
  final Endpoint generateCampaignQr;
  final CustomFunctionHandle buildQrUrl;
  final CustomFunctionHandle buildAudienceSuggestion;
}

_MarketingApiResources _declareMarketingApiResources(
  App app, {
  bool declareCustomFunctions = true,
}) {
  final ipInfo = app.struct('MarketingIpInfo', {
    'ip': string,
    'city': string,
    'region': string,
    'country': string,
    'org': string,
  });

  final getVisitorIpInfo = Endpoint.get(
    'GetVisitorIpInfo',
    'https://ipinfo.io/json',
    response: ipInfo,
  );

  final generateCampaignQr = Endpoint.get(
    'GenerateCampaignQr',
    'https://api.qrserver.com/v1/create-qr-code/?size=[size]&data=[data]',
    variables: {'size': string, 'data': string},
    settings: const EndpointSettings(noProxyForTest: true),
  );

  app.api(getVisitorIpInfo);
  app.api(generateCampaignQr);

  final buildQrUrl =
      declareCustomFunctions
          ? app.customFunction(
            'buildCampaignQrUrl',
            args: {'campaignUrl': string},
            returns: string,
            code: _buildCampaignQrUrlCode,
            description:
                'Builds a QR Server image URL for a campaign landing page.',
          )
          : CustomFunctionHandle(
            name: 'buildCampaignQrUrl',
            args: {'campaignUrl': string},
            returnType: string,
          );

  final buildAudienceSuggestion =
      declareCustomFunctions
          ? app.customFunction(
            'buildAudienceSuggestion',
            args: {'city': string, 'countryName': string},
            returns: string,
            code: _buildAudienceSuggestionCode,
            description: 'Formats a short marketing targeting recommendation.',
          )
          : CustomFunctionHandle(
            name: 'buildAudienceSuggestion',
            args: {'city': string, 'countryName': string},
            returnType: string,
          );

  return _MarketingApiResources(
    getVisitorIpInfo: getVisitorIpInfo,
    generateCampaignQr: generateCampaignQr,
    buildQrUrl: buildQrUrl,
    buildAudienceSuggestion: buildAudienceSuggestion,
  );
}

void _updateMarketingCustomFunctions(App app) {
  app.raw((project) {
    for (final function in project.customCode.customFunctions) {
      switch (function.identifier.name) {
        case 'buildCampaignQrUrl':
          function.code = _buildCampaignQrUrlCode;
        case 'buildAudienceSuggestion':
          function.code = _buildAudienceSuggestionCode;
      }
    }
  });
}

void _ensureMarketingApiPage(App app, _MarketingApiResources resources) {
  app.ensurePage(
    'MarketingAPIs',
    route: '/marketing-apis',
    description:
        'Shows two external marketing APIs: visitor geolocation and campaign QR generation.',
    state: {
      'campaignLandingUrl': string.withDefault(
        'https://smartnexus-marketing.web.app/campaign/demo',
      ),
      'qrUrl': string.withDefault(
        'https://api.qrserver.com/v1/create-qr-code/?size=180x180&data=https%3A%2F%2Fsmartnexus-marketing.web.app%2Fcampaign%2Fdemo',
      ),
      'visitorIp': string.withDefault(''),
      'visitorCity': string.withDefault(''),
      'visitorRegion': string.withDefault(''),
      'visitorCountry': string.withDefault(''),
      'visitorOrg': string.withDefault(''),
      'audienceSuggestion': string.withDefault(
        'Clique sur Actualiser localisation pour obtenir une suggestion de ciblage.',
      ),
    },
    onLoad: _visitorIpActions(resources),
    body: Scaffold(
      appBar: AppBar(title: 'Marketing APIs'),
      body: _marketingApiPageBody(resources),
    ),
  );
}

void _updateExistingMarketingApiPage(
  App app,
  _MarketingApiResources resources,
) {
  app.editPageOnLoad('MarketingAPIs', _visitorIpActions(resources));
  app.editPage('MarketingAPIs', (page) {
    page.ensureReplaced(page.slot('body'), _marketingApiPageBody(resources));
  });
}

void _removeLegacyMarketingApiArtifacts(App app) {
  app.raw((project) {
    project.backend.apiConfig.endpoints.removeWhere(
      (endpoint) => endpoint.identifier.name == 'GetVisitorLocation',
    );
    project.backend.dataSchemaConfig.dataStructs.removeWhere(
      (struct) => struct.identifier.name == 'MarketingLocationInfo',
    );
  });
}

void addMarketingApiDashboardLink(App app) {
  app.editPage('MainDashboard', (page) {
    page.ensureInsertedAfter(
      page.findByKey('Row_gnp5o04y'),
      Container(
        name: 'MarketingApiDashboardLink',
        width: double.infinity,
        height: 56,
        borderRadius: 12,
        borderColor: Colors.secondary,
        borderWidth: 1,
        color: Colors.hex(0xFF07111C),
        onTap: Navigate(
          'MarketingAPIs',
          transition: const NavigateTransition(NavigateTransitionType.fadeIn),
        ),
        child: Row(
          mainAxis: MainAxis.center,
          spacing: 8,
          children: [
            Icon('api', size: 20, color: Colors.secondary),
            Text(
              'Outils API Marketing',
              style: Styles.bodyMedium,
              color: Colors.secondary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  });
}

List<DslAction> _visitorIpActions(_MarketingApiResources resources) => [
  ApiCall(
    resources.getVisitorIpInfo,
    outputAs: 'visitorIpInfoResult',
    onSuccess:
        (res) => [
          SetState('visitorIp', res['ip']),
          SetState('visitorCity', res['city']),
          SetState('visitorRegion', res['region']),
          SetState('visitorCountry', res['country']),
          SetState('visitorOrg', res['org']),
          SetState(
            'audienceSuggestion',
            CustomFunction(
              resources.buildAudienceSuggestion,
              args: {'city': res['city'], 'countryName': res['country']},
            ),
          ),
        ],
    onFailure: [Snackbar('Geolocalisation indisponible')],
  ),
];

DslWidget _marketingApiPageBody(_MarketingApiResources resources) => Container(
  name: 'MarketingApiPageBody',
  color: Colors.hex(0xFF050A12),
  padding: EdgeInsets.all(20),
  child: Column(
    scrollable: true,
    crossAxis: CrossAxis.start,
    spacing: 18,
    children: [
      _apiHeader(),
      _locationApiCard(resources),
      _qrApiCard(resources.generateCampaignQr, resources.buildQrUrl),
      Button(
        'Retour dashboard',
        icon: 'arrow_back',
        width: double.infinity,
        height: 48,
        variant: ButtonVariant.outlined,
        borderRadius: 12,
        textColor: Colors.secondary,
        onTap: NavigateBack(),
        name: 'MarketingApiBackButton',
      ),
    ],
  ),
);

DslWidget _apiHeader() => Column(
  crossAxis: CrossAxis.start,
  spacing: 6,
  children: [
    Text(
      'APIs Marketing',
      style: Styles.headlineMedium,
      color: Colors.info,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    Text(
      'Deux integrations externes sans cle: localisation IP pour ciblage et QR code de campagne.',
      style: Styles.bodyMedium,
      color: Colors.secondaryText,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    ),
  ],
);

DslWidget _locationApiCard(_MarketingApiResources resources) => Container(
  name: 'VisitorLocationApiCard',
  width: double.infinity,
  padding: EdgeInsets.all(16),
  borderRadius: 14,
  borderColor: Colors.hex(0xFF0A6BB8),
  borderWidth: 1,
  color: Colors.hex(0xFF07111C),
  shadow: const Shadow(blur: 16, dy: 4, color: HexColor(0x44008EE8)),
  child: Column(
    crossAxis: CrossAxis.start,
    spacing: 12,
    children: [
      _cardTitle('travel_explore', 'API 1 - Geolocalisation IP'),
      Text(
        'ipinfo.io detecte la zone actuelle pour proposer un ciblage marketing local.',
        style: Styles.bodySmall,
        color: Colors.secondaryText,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      Row(
        spacing: 10,
        children: [
          Expanded(_metricPill('Ville', State('visitorCity'))),
          Expanded(_metricPill('Pays', State('visitorCountry'))),
        ],
      ),
      _infoLine('IP', State('visitorIp')),
      _infoLine('Region', State('visitorRegion')),
      _infoLine('Fournisseur', State('visitorOrg')),
      Container(
        width: double.infinity,
        padding: EdgeInsets.all(12),
        borderRadius: 12,
        color: Colors.hex(0x1518D8E8),
        child: Text(
          State('audienceSuggestion'),
          style: Styles.bodyMedium,
          color: Colors.info,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      Button(
        'Actualiser localisation',
        icon: 'refresh',
        width: double.infinity,
        height: 46,
        borderRadius: 12,
        color: Colors.secondary,
        textColor: Colors.info,
        onTap: ApiCall(
          resources.getVisitorIpInfo,
          outputAs: 'visitorIpInfoRefresh',
          onSuccess:
              (res) => [
                SetState('visitorIp', res['ip']),
                SetState('visitorCity', res['city']),
                SetState('visitorRegion', res['region']),
                SetState('visitorCountry', res['country']),
                SetState('visitorOrg', res['org']),
                SetState(
                  'audienceSuggestion',
                  CustomFunction(
                    resources.buildAudienceSuggestion,
                    args: {'city': res['city'], 'countryName': res['country']},
                  ),
                ),
                Snackbar('Localisation mise a jour'),
              ],
          onFailure: [Snackbar('Erreur API geolocalisation')],
        ),
        name: 'RefreshLocationApiButton',
      ),
    ],
  ),
);

DslWidget _qrApiCard(
  Endpoint generateCampaignQr,
  CustomFunctionHandle buildQrUrl,
) => Container(
  name: 'CampaignQrApiCard',
  width: double.infinity,
  padding: EdgeInsets.all(16),
  borderRadius: 14,
  borderColor: Colors.hex(0xFF0A6BB8),
  borderWidth: 1,
  color: Colors.hex(0xFF07111C),
  shadow: const Shadow(blur: 16, dy: 4, color: HexColor(0x44008EE8)),
  child: Column(
    crossAxis: CrossAxis.start,
    spacing: 12,
    children: [
      _cardTitle('qr_code_2', 'API 2 - QR Code campagne'),
      Text(
        'QR Server genere une image scannable pour une landing page ou une offre de campagne.',
        style: Styles.bodySmall,
        color: Colors.secondaryText,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      TextField(
        label: 'Lien campagne',
        hint: 'https://smartnexus-marketing.web.app/campaign/demo',
        prefixIcon: 'link',
        keyboard: Keyboard.text,
        onChanged: SetState('campaignLandingUrl', TextValue()),
        name: 'CampaignUrlField',
      ),
      Container(
        width: double.infinity,
        padding: EdgeInsets.all(14),
        borderRadius: 14,
        color: Colors.info,
        alignment: Alignment.center,
        child: Image(
          State('qrUrl'),
          width: 180,
          height: 180,
          fit: ImageFit.contain,
          borderRadius: 10,
          name: 'CampaignQrImage',
        ),
      ),
      Button(
        'Generer QR campagne',
        icon: 'qr_code_2',
        width: double.infinity,
        height: 46,
        borderRadius: 12,
        color: Colors.secondary,
        textColor: Colors.info,
        onTap: [
          SetState(
            'qrUrl',
            CustomFunction(
              buildQrUrl,
              args: {'campaignUrl': State('campaignLandingUrl')},
            ),
          ),
          ApiCall(
            generateCampaignQr,
            outputAs: 'campaignQrProbe',
            params: {'size': '180x180', 'data': State('campaignLandingUrl')},
            onSuccess: (_) => [Snackbar('QR code genere')],
            onFailure: [Snackbar('Erreur API QR code')],
          ),
        ],
        name: 'GenerateQrApiButton',
      ),
      Row(
        spacing: 10,
        children: [
          Expanded(
            Button(
              'Copier URL',
              icon: 'content_copy',
              height: 42,
              borderRadius: 12,
              variant: ButtonVariant.outlined,
              textColor: Colors.secondary,
              onTap: [
                CopyToClipboard(State('qrUrl')),
                Snackbar('URL du QR copiee'),
              ],
              name: 'CopyQrUrlButton',
            ),
          ),
          Expanded(
            Button(
              'Ouvrir',
              icon: 'open_in_new',
              height: 42,
              borderRadius: 12,
              variant: ButtonVariant.outlined,
              textColor: Colors.secondary,
              onTap: LaunchUrl(State('qrUrl')),
              name: 'OpenQrUrlButton',
            ),
          ),
        ],
      ),
    ],
  ),
);

DslWidget _cardTitle(String icon, String title) => Row(
  spacing: 10,
  children: [
    Container(
      width: 38,
      height: 38,
      borderRadius: 10,
      color: Colors.hex(0x1518D8E8),
      alignment: Alignment.center,
      child: Icon(icon, size: 21, color: Colors.secondary),
    ),
    Expanded(
      Text(
        title,
        style: Styles.titleMedium,
        color: Colors.info,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    ),
  ],
);

DslWidget _metricPill(String label, Object value) => Container(
  padding: EdgeInsets.all(12),
  borderRadius: 12,
  color: Colors.hex(0xFF101827),
  child: Column(
    crossAxis: CrossAxis.start,
    spacing: 4,
    children: [
      Text(label, style: Styles.labelSmall, color: Colors.secondaryText),
      Text(
        value,
        style: Styles.bodyMedium,
        color: Colors.info,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    ],
  ),
);

DslWidget _infoLine(String label, Object value) => Row(
  spacing: 8,
  children: [
    Text(
      '$label:',
      style: Styles.bodySmall,
      color: Colors.secondaryText,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    Expanded(
      Text(
        value,
        style: Styles.bodySmall,
        color: Colors.info,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    ),
  ],
);
