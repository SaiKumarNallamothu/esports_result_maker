import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/ad_service.dart';
import '../../data/game_info.dart';
import '../../data/models.dart';
import '../../theme/theme.dart';
import '../../viewmodels/tournament_viewmodel.dart';
import '../../widgets/ui_kit.dart';
import '../scoring_presets_screen.dart';
import 'team_management_screen.dart';

class CreateTournamentScreen extends StatefulWidget {
  const CreateTournamentScreen({super.key});

  @override
  State<CreateTournamentScreen> createState() => _CreateTournamentScreenState();
}

class _CreateTournamentScreenState extends State<CreateTournamentScreen> {
  static const _defaultPresets = {
    'bgmi': 'bgmi_default',
    'pubg': 'pubg_default',
    'freefire': 'freefire_default',
  };
  static const _maxTeams = 1024;

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _teams = TextEditingController(text: '16');
  final _matches = TextEditingController(text: '5');
  final _qualify = TextEditingController(text: '8');

  String _game = 'bgmi';
  String _format = 'classic'; // or 'group_fixtures'
  int _teamsPerMatch = 16;
  int _teamsPerGroup = 16;
  bool _autoGroups = true;
  String? _presetId = 'bgmi_default';
  bool _creating = false;

  bool get _grouped => _format == 'group_fixtures';
  int get _teamCount => (int.tryParse(_teams.text) ?? 16).clamp(1, _maxTeams);
  int get _matchCount => (int.tryParse(_matches.text) ?? 5).clamp(1, 50);

  @override
  void initState() {
    super.initState();
    // Finishing this form shows an interstitial, so load one now.
    AdService.preloadInterstitial();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TournamentViewModel>().loadPresets();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _teams.dispose();
    _matches.dispose();
    _qualify.dispose();
    super.dispose();
  }

  PointSystem _preset(List<PointSystem> presets) =>
      presets.firstWhere((p) => p.id == _presetId, orElse: () => presets.first);

  static const _greek = [
    'Alpha', 'Beta', 'Gamma', 'Delta', 'Epsilon', 'Zeta', 'Eta', 'Theta', //
    'Iota', 'Kappa', 'Lambda', 'Mu', 'Nu', 'Xi', 'Omicron', 'Pi', 'Rho',
    'Sigma', 'Tau', 'Upsilon', 'Phi', 'Chi', 'Psi', 'Omega',
  ];

  List<String> get _groupNames {
    if (!_autoGroups) return ['Group Alpha', 'Group Beta'];
    return [
      for (var i = 0; i < (_teamCount / _teamsPerGroup).ceil(); i++)
        'Group ${i < _greek.length ? _greek[i] : i + 1}',
    ];
  }

  Future<void> _submit(TournamentViewModel viewModel) async {
    if (!_formKey.currentState!.validate() || viewModel.presets.isEmpty) return;
    setState(() => _creating = true);
    final groups = _grouped ? _groupNames : null;
    await viewModel.createTournament(
      name: _name.text.trim(),
      numberOfMatches: _matchCount,
      numberOfTeams: _teamCount,
      pointSystem: _preset(viewModel.presets),
      format: _format,
      numberOfGroups: groups?.length,
      gameCategory: _game,
      groupNames: groups,
      qualifyCount:
          _grouped ? (int.tryParse(_qualify.text) ?? 8).clamp(1, 999) : null,
      teamsPerMatch: _grouped ? _teamsPerMatch : null,
    );
    if (!mounted) return;
    AdService.showInterstitial(() {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const TeamManagementScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TournamentViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('New tournament')),
      body: Form(
        key: _formKey,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _name,
                    style: AppText.body,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Tournament name',
                      hintText: 'Friday Night Scrims',
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Give your tournament a name'
                        : null,
                  ),
                  _heading('Game'),
                  _buildGames(),
                  _heading('Format'),
                  _buildFormats(),
                  const SizedBox(height: 24),
                  _countRow('Matches', _matches, 50),
                  const SizedBox(height: 20),
                  _countRow('Teams', _teams, _maxTeams),
                  const SizedBox(height: 10),
                  _options(
                    _grouped ? const [32, 48, 64, 128] : const [8, 12, 16, 20, 24],
                    selected: _teamCount,
                    onSelected: (n) => _teams.text = '$n',
                  ),
                  if (_grouped) ...[
                    const SizedBox(height: 24),
                    _buildGroupOptions(),
                  ],
                  _heading('Scoring'),
                  if (viewModel.presets.isNotEmpty)
                    _buildScoring(viewModel.presets),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomActions(
        child: FilledButton(
          onPressed: _creating ? null : () => _submit(viewModel),
          child: const Text('Create and add teams'),
        ),
      ),
    );
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 26, bottom: 10),
        child: Text(text, style: AppText.section),
      );

  Widget _buildGames() {
    return Row(
      children: [
        for (final (i, game) in GameInfo.all.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: SelectTile(
              selected: _game == game.id,
              padding: const EdgeInsets.fromLTRB(4, 14, 4, 12),
              onTap: () => setState(() {
                _game = game.id;
                _presetId = _defaultPresets[game.id] ?? _presetId;
              }),
              child: Column(
                children: [
                  Container(
                    width: 22,
                    height: 5,
                    decoration: ShapeDecoration(
                      color: _game == game.id ? AppColors.onAccent : game.color,
                      shape: cutCorner(3),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FittedBox(child: Text(game.label)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFormats() {
    Widget option(String id, String title, String description) {
      final selected = _format == id;
      return Expanded(
        child: SelectTile(
          selected: selected,
          onTap: () => setState(() {
            _format = id;
            // Groups need at least two groups' worth of teams.
            if (_grouped && _teamCount <= _teamsPerGroup) {
              _teams.text = '${_teamsPerGroup * 2}';
            }
          }),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 19)),
              const SizedBox(height: 4),
              Text(
                description,
                style: AppText.small.copyWith(
                  color: selected ? AppColors.onAccent : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          option('classic', 'One lobby', 'Every team plays every match'),
          const SizedBox(width: 10),
          option('group_fixtures', 'Groups', 'Groups meet in turn, best qualify'),
        ],
      ),
    );
  }

  Widget _countRow(String label, TextEditingController controller, int max) {
    return Row(
      children: [
        Expanded(child: Text(label, style: AppText.section)),
        CountField(
          controller: controller,
          label: label.toLowerCase(),
          min: 1,
          max: max,
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }

  Widget _options(
    List<int> values, {
    required int selected,
    required ValueChanged<int> onSelected,
  }) {
    return Row(
      children: [
        for (final (i, value) in values.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: SelectTile(
              selected: value == selected,
              padding: const EdgeInsets.symmetric(vertical: 12),
              onTap: () => setState(() => onSelected(value)),
              child: Text('$value', textAlign: TextAlign.center),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildGroupOptions() {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _countRow('Qualify per group', _qualify, 999),
          const SizedBox(height: 18),
          const Text('Teams per match', style: AppText.section),
          const SizedBox(height: 8),
          _options(
            const [12, 16, 20],
            selected: _teamsPerMatch,
            onSelected: (n) => _teamsPerMatch = n,
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _autoGroups,
            onChanged: (value) => setState(() => _autoGroups = value),
            title: const Text('Create groups for me', style: AppText.section),
            subtitle: Text(
              _autoGroups
                  ? 'Makes ${_groupNames.length} ${_groupNames.length == 1 ? 'group' : 'groups'} from $_teamCount teams'
                  : 'Starts with two groups you can edit',
              style: AppText.small,
            ),
          ),
          if (_autoGroups) ...[
            const SizedBox(height: 8),
            const Text('Teams per group', style: AppText.section),
            const SizedBox(height: 8),
            _options(
              const [8, 12, 16, 20, 24],
              selected: _teamsPerGroup,
              onSelected: (n) => _teamsPerGroup = n,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScoring(List<PointSystem> presets) {
    final preset = _preset(presets);
    return Panel(
      onTap: () => _pickScoring(presets),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(preset.name, style: AppText.name)),
              Text(
                'Change',
                style: AppText.button.copyWith(
                  fontSize: 16,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PointsChart(preset),
          const SizedBox(height: 10),
          Text(
            'Points by position, plus ${preset.finishPoints} per kill',
            style: AppText.small,
          ),
        ],
      ),
    );
  }

  Future<void> _pickScoring(List<PointSystem> presets) async {
    final current = _preset(presets).id;
    final picked = await showAppSheet<String>(
      context,
      title: 'Scoring system',
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final preset in presets)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SelectTile(
                selected: preset.id == current,
                onTap: () => Navigator.pop(context, preset.id),
                child: Text(preset.name),
              ),
            ),
        ],
      ),
    );
    if (picked != null && mounted) setState(() => _presetId = picked);
  }
}
