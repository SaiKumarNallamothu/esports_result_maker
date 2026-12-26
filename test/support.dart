import 'dart:async';
import 'dart:convert';

import 'package:esports_result_maker/data/ad_service.dart';
import 'package:esports_result_maker/data/models.dart';
import 'package:esports_result_maker/data/pro_service.dart';
import 'package:esports_result_maker/theme/theme.dart';
import 'package:esports_result_maker/viewmodels/tournament_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:provider/provider.dart';

/// Opens the app's storage in memory, holding [tournaments], with ads off.
Future<TournamentViewModel> startApp(List<Tournament> tournaments) async {
  AdService.enabled = false;
  if (!Hive.isAdapterRegistered(0)) {
    Hive
      ..registerAdapter(TeamAdapter())
      ..registerAdapter(PointSystemAdapter())
      ..registerAdapter(MatchResultAdapter())
      ..registerAdapter(TournamentAdapter())
      ..registerAdapter(MatchAdapter());
  }
  await Hive.close();
  await Hive.openBox<Tournament>('tournaments_box', bytes: Uint8List(0));
  await Hive.openBox<PointSystem>('presets_box', bytes: Uint8List(0));
  await Hive.openBox<String>('settings_box', bytes: Uint8List(0));
  for (final t in tournaments) {
    await Hive.box<Tournament>('tournaments_box').put(t.id, t);
  }
  final viewModel = TournamentViewModel()
    ..loadTournaments()
    ..loadPresets();
  if (tournaments.isNotEmpty) viewModel.setActiveTournament(tournaments.first);
  return viewModel;
}

/// A Google Play that answers from memory.
class FakeStore implements ProStore {
  final _updates = StreamController<List<PurchaseDetails>>.broadcast(sync: true);
  /// Empty means not sold in this country. Null means Play can't be reached.
  List<ProPlan>? offers = const [
    ProPlan(id: ProStore.monthlyId, price: '₹79.00', rawPrice: 79, currencySymbol: '₹'),
    ProPlan(id: ProStore.yearlyId, price: '₹499.00', rawPrice: 499, currencySymbol: '₹'),
  ];

  /// What the account owns. Null means Play can't be reached.
  List<PurchaseDetails>? owned = [];
  bool opens = true;

  /// Delays the answer about what is owned.
  Future<void>? hold;
  final bought = <String>[];
  final completed = <String>[];

  static PurchaseDetails purchase(String id, PurchaseStatus status, {bool unconfirmed = false}) =>
      PurchaseDetails(
        productID: id,
        verificationData: PurchaseVerificationData(
          localVerificationData: '',
          serverVerificationData: '',
          source: 'fake',
        ),
        transactionDate: null,
        status: status,
      )..pendingCompletePurchase = unconfirmed;

  void send(PurchaseDetails purchase) => _updates.add([purchase]);

  @override
  Stream<List<PurchaseDetails>> get updates => _updates.stream;
  @override
  Future<List<ProPlan>?> plans() async => offers;
  @override
  Future<bool> buy(ProPlan plan) async {
    bought.add(plan.id);
    return opens;
  }

  @override
  Future<void> complete(PurchaseDetails purchase) async => completed.add(purchase.productID);
  @override
  Future<List<PurchaseDetails>?> active() async {
    final answer = owned;
    await hold;
    return answer;
  }
}

/// A service whose account has Pro if [owned].
Future<ProService> startPro({bool owned = false, FakeStore? store}) async {
  final fake = store ?? FakeStore();
  if (owned) {
    fake.owned = [FakeStore.purchase(ProStore.yearlyId, PurchaseStatus.purchased)];
  }
  final pro = ProService(fake);
  await pro.start();
  addTearDown(pro.dispose);
  return pro;
}

/// Without [pro], the user has the free version.
Widget wrapApp(TournamentViewModel viewModel, Widget home, {ProService? pro}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: viewModel),
        if (pro == null)
          ChangeNotifierProvider(create: (_) => ProService(FakeStore()))
        else
          ChangeNotifierProvider.value(value: pro),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: home,
      ),
    );

/// Tests draw text as boxes unless the bundled fonts are loaded by hand.
Future<void> loadAppFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest) {
    final loader = FontLoader(family['family'] as String);
    for (final font in family['fonts'] as List) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

const sampleNames = [
  'Night Owls', 'Team Vortex', 'Crimson Hawks', 'Delta Nine', 'Rogue Tigers', 'Paper Planes',
  'Iron Lotus', 'Midnight Express Esports', 'Zero Hour', 'Coastline', 'Team 11', 'Silent Storm',
  'Bravo Unit', 'Last Lap', 'Monsoon', 'Sky Raiders', 'Kite Squad', 'Old Town', 'Redline',
  'Team 20', 'Northern Lights Gaming Club', 'Echo', 'Saffron Six', 'Granite', 'Blue Hour',
];

Tournament sampleTournament({
  String id = 't1',
  String name = 'Summer Scrims S1',
  int teams = 16,
  int matches = 6,
  int played = 4,
  String game = 'bgmi',
  List<String>? groups,
  bool adjustments = false,
}) {
  final list = [
    for (var i = 0; i < teams; i++)
      Team(
        id: '$id-$i',
        name: sampleNames[i % sampleNames.length],
        group: groups?[i % groups.length],
      ),
  ];
  return Tournament(
    id: id,
    name: name,
    numberOfMatches: matches,
    numberOfTeams: teams,
    teams: list,
    pointSystem: PointSystem.bgisNew,
    createdAt: DateTime(2026, 12, 1),
    gameCategory: game,
    format: groups == null ? 'classic' : 'group_fixtures',
    groupNames: groups,
    qualifyCount: groups == null ? null : 3,
    matches: [
      for (var m = 1; m <= matches; m++)
        Match(
          matchNumber: m,
          playingGroups: groups?.take(2).toList(),
          results: m > played
              ? []
              : [
                  for (var i = 0; i < teams; i++)
                    if (groups == null || i % groups.length < 2)
                      MatchResult(
                        teamId: '$id-$i',
                        placement: (i * 5 + m * 3) % teams + 1,
                        finishes: (i * 7 + m * 5) % 12 + (i < 3 ? 6 : 0),
                        bonusPoints: adjustments && i == 1 ? 2 : 0,
                        penaltyPoints: adjustments && i == 4 ? 3 : 0,
                      ),
                ],
        ),
    ],
  );
}
