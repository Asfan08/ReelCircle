import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config.dart';
import 'core/device_id.dart';
import 'data/local/app_database.dart';
import 'data/local/party_local_source.dart';
import 'data/local/pending_ops_dao.dart';
import 'data/local/title_local_source.dart';
import 'data/remote/api_client.dart';
import 'data/repositories/party_repository.dart';
import 'data/repositories/title_repository.dart';
import 'data/sync/sync_service.dart';
import 'viewmodels/party_viewmodel.dart';
import 'viewmodels/settings_viewmodel.dart';
import 'viewmodels/sync_viewmodel.dart';
import 'viewmodels/title_viewmodel.dart';

/// Composition root: builds every layer once and hands the ViewModels to the
/// widget tree with Provider.
///
///   Views  ->  ViewModels  ->  Repositories  ->  Local DB (SQLite) + Outbox
///                                                     ^
///                                   SyncService <-> REST API (Node/Express)
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final deviceId = await DeviceId.load(prefs);
  final database = await AppDatabase.open();

  // Data layer
  final titleLocal = TitleLocalSource(database);
  final partyLocal = PartyLocalSource(database);
  final pendingOps = PendingOpsDao(database);
  final api = ApiClient(baseUrl: AppConfig.apiBaseUrl, deviceId: deviceId);
  final sync = SyncService(
    api: api,
    pendingOps: pendingOps,
    localSources: {
      TitleRepository.entity: titleLocal,
      PartyRepository.entity: partyLocal,
    },
    prefs: prefs,
  );
  final titleRepo = TitleRepository(local: titleLocal, pendingOps: pendingOps, sync: sync, database: database);
  final partyRepo = PartyRepository(local: partyLocal, pendingOps: pendingOps, sync: sync, database: database);

  await sync.start();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsViewModel(prefs)),
        ChangeNotifierProvider(create: (_) => TitleViewModel(titleRepo)),
        ChangeNotifierProvider(create: (_) => PartyViewModel(partyRepo)),
        ChangeNotifierProvider(
          create: (_) => SyncViewModel(
            service: sync,
            pendingOps: pendingOps,
            database: database,
            deviceId: deviceId,
            serverUrl: AppConfig.apiBaseUrl,
          ),
        ),
      ],
      child: const ReelCircleApp(),
    ),
  );
}
