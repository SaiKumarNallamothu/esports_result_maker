import 'package:hive_flutter/hive_flutter.dart';
import 'brand.dart';
import 'models.dart';

class HiveService {
  static const String _tournamentsBoxName = 'tournaments_box';
  static const String _presetsBoxName = 'presets_box';
  static const String _settingsBoxName = 'settings_box';

  static Future<void> init() async {
    await Hive.initFlutter();
    await openBoxes();
  }

  static Future<void> openBoxes() async {
    // Register Hive Adapters
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(TeamAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(PointSystemAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(MatchResultAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(TournamentAdapter());
    }
    if (!Hive.isAdapterRegistered(4)) {
      Hive.registerAdapter(MatchAdapter());
    }

    // Open boxes with schema corruption / mismatch fallback
    try {
      await Hive.openBox<Tournament>(_tournamentsBoxName);
    } catch (e) {
      await Hive.deleteBoxFromDisk(_tournamentsBoxName);
      await Hive.openBox<Tournament>(_tournamentsBoxName);
    }

    try {
      await Hive.openBox<PointSystem>(_presetsBoxName);
    } catch (e) {
      await Hive.deleteBoxFromDisk(_presetsBoxName);
      await Hive.openBox<PointSystem>(_presetsBoxName);
    }

    try {
      await Hive.openBox<String>(_settingsBoxName);
    } catch (e) {
      await Hive.deleteBoxFromDisk(_settingsBoxName);
      await Hive.openBox<String>(_settingsBoxName);
    }
  }

  // --- Settings ---

  Box<String> get _settingsBox => Hive.box<String>(_settingsBoxName);

  /// The result template used last, so a series keeps one look.
  String? get lastTemplateId => _settingsBox.get('last_template');

  Future<void> saveLastTemplateId(String id) => _settingsBox.put('last_template', id);

  /// Google Play's last answer about Pro, for when there is no connection.
  bool get isPro => _settingsBox.get('pro') == 'yes';

  Future<void> saveIsPro(bool value) => _settingsBox.put('pro', value ? 'yes' : 'no');

  Brand get brand => Brand(
        name: _settingsBox.get('brand_name') ?? '',
        line: _settingsBox.get('brand_line') ?? '',
        logoPath: _settingsBox.get('brand_logo'),
      );

  Future<void> saveBrand(Brand brand) async {
    await _settingsBox.put('brand_name', brand.name);
    await _settingsBox.put('brand_line', brand.line);
    final logo = brand.logoPath;
    logo == null ? await _settingsBox.delete('brand_logo') : await _settingsBox.put('brand_logo', logo);
  }

  // --- Tournament CRUD ---

  Box<Tournament> get _tournamentsBox => Hive.box<Tournament>(_tournamentsBoxName);

  List<Tournament> getAllTournaments() {
    final list = _tournamentsBox.values.toList();
    // Sort by creation date descending (newest first)
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> saveTournament(Tournament tournament) async {
    await _tournamentsBox.put(tournament.id, tournament);
  }

  Future<void> deleteTournament(String id) async {
    await _tournamentsBox.delete(id);
  }

  // --- Point System Presets CRUD ---

  Box<PointSystem> get _presetsBox => Hive.box<PointSystem>(_presetsBoxName);

  List<PointSystem> getAllPresets() {
    return [..._builtInPresets, ..._presetsBox.values];
  }

  static List<PointSystem> get _builtInPresets => [
        PointSystem.bgmiDefault,
        PointSystem.bgisNew,
        PointSystem.pubgDefault,
        PointSystem.freeFireDefault,
      ];

  static bool isBuiltInPreset(String id) => _builtInPresets.any((p) => p.id == id);

  Future<void> savePreset(PointSystem preset) async {
    await _presetsBox.put(preset.id, preset);
  }

  Future<void> deletePreset(String id) async {
    await _presetsBox.delete(id);
  }
}
