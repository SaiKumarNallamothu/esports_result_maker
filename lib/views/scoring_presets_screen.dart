import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/hive_service.dart';
import '../data/models.dart';
import '../theme/theme.dart';
import '../viewmodels/tournament_viewmodel.dart';
import '../widgets/ui_kit.dart';

const _tiebreakerNames = {
  'wwcd': 'Wins',
  'finishes': 'Kills',
  'placementPoints': 'Placement points',
};

class ScoringPresetsScreen extends StatefulWidget {
  const ScoringPresetsScreen({super.key});

  @override
  State<ScoringPresetsScreen> createState() => _ScoringPresetsScreenState();
}

class _ScoringPresetsScreenState extends State<ScoringPresetsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TournamentViewModel>().loadPresets();
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TournamentViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Scoring systems')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: viewModel.presets.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _buildPreset(viewModel, viewModel.presets[i]),
          ),
        ),
      ),
      bottomNavigationBar: BottomActions(
        child: FilledButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const _NewPresetScreen()),
          ),
          icon: const Icon(Icons.add),
          label: const Text('New scoring system'),
        ),
      ),
    );
  }

  Widget _buildPreset(TournamentViewModel viewModel, PointSystem preset) {
    final builtIn = HiveService.isBuiltInPreset(preset.id);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(preset.name, style: AppText.section)),
              if (!builtIn)
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  color: AppColors.danger,
                  tooltip: 'Delete ${preset.name}',
                  onPressed: () => _delete(viewModel, preset),
                ),
            ],
          ),
          const SizedBox(height: 12),
          PointsChart(preset),
          const SizedBox(height: 12),
          Text(
            '${preset.finishPoints} per kill. Ties: '
            '${preset.tiebreakerOrder.map((t) => _tiebreakerNames[t] ?? t).join(', then ').toLowerCase()}.',
            style: AppText.small,
          ),
        ],
      ),
    );
  }

  Future<void> _delete(TournamentViewModel viewModel, PointSystem preset) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Delete scoring system?',
      message:
          'Tournaments already using "${preset.name}" keep their points.',
      action: 'Delete',
    );
    if (confirmed) await viewModel.deleteCustomPreset(preset.id);
  }
}

/// Placement points as bars, so two systems can be compared at a glance.
class PointsChart extends StatelessWidget {
  final PointSystem system;
  const PointsChart(this.system, {super.key});

  @override
  Widget build(BuildContext context) {
    final values = [
      for (var place = 1; place <= 12; place++)
        system.positionPoints[place] ?? 0,
    ];
    final best = values.fold(1, (a, b) => a > b ? a : b);
    return Semantics(
      label: 'Points by position: '
          '${[for (final (i, v) in values.indexed) '${i + 1}: $v'].join(', ')}',
      excludeSemantics: true,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (i, value) in values.indexed)
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '$value',
                      maxLines: 1,
                      style: AppText.name.copyWith(
                        fontSize: 15,
                        color: value > 0 ? AppColors.text : AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      height: 3 + 37 * (value.clamp(0, best) / best),
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      color: i == 0
                          ? AppColors.accent
                          : value > 0
                              ? const Color(0xFF6B6B76)
                              : AppColors.line,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '#${i + 1}',
                      maxLines: 1,
                      style: AppText.small.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NewPresetScreen extends StatefulWidget {
  const _NewPresetScreen();

  @override
  State<_NewPresetScreen> createState() => _NewPresetScreenState();
}

class _NewPresetScreenState extends State<_NewPresetScreen> {
  static const _places = 16;
  static const _defaults = [15, 12, 10, 8, 6, 4, 2, 1, 1, 1, 1, 1, 0, 0, 0, 0];

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _kill = TextEditingController(text: '1');
  final _points = [
    for (final value in _defaults) TextEditingController(text: '$value'),
  ];
  final _tiebreakers = ['wwcd', 'finishes', 'placementPoints'];

  @override
  void dispose() {
    _name.dispose();
    _kill.dispose();
    for (final c in _points) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await context.read<TournamentViewModel>().saveCustomPreset(
          _name.text.trim(),
          {
            for (final (i, c) in _points.indexed)
              i + 1: int.tryParse(c.text) ?? 0,
          },
          int.tryParse(_kill.text) ?? 1,
          List.of(_tiebreakers),
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New scoring system')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                TextFormField(
                  controller: _name,
                  style: AppText.body,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    hintText: 'Friday League',
                  ),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Give this scoring system a name'
                      : null,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(
                      child: Text('Points per kill', style: AppText.section),
                    ),
                    CountField(
                      controller: _kill,
                      label: 'points per kill',
                      max: 99,
                      onChanged: (_) {},
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text('Break ties by', style: AppText.section),
                const SizedBox(height: 2),
                const Text('Drag to change the order.', style: AppText.small),
                const SizedBox(height: 8),
                ReorderableListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  onReorderItem: (from, to) => setState(
                    () => _tiebreakers.insert(to, _tiebreakers.removeAt(from)),
                  ),
                  children: [
                    for (final (i, id) in _tiebreakers.indexed)
                      ReorderableDragStartListener(
                        key: ValueKey(id),
                        index: i,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Panel(
                            cut: 8,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Text('${i + 1}', style: AppText.number),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    _tiebreakerNames[id]!,
                                    style: AppText.body,
                                  ),
                                ),
                                const Icon(
                                  Icons.drag_handle,
                                  color: AppColors.muted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text('Points by position', style: AppText.section),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisExtent: 64,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: _places,
                  itemBuilder: (_, i) => TextFormField(
                    controller: _points[i],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: AppText.number,
                    decoration: InputDecoration(
                      labelText: '#${i + 1}',
                      errorStyle: const TextStyle(height: 0.01, fontSize: 0.1),
                    ),
                    validator: (value) =>
                        int.tryParse(value ?? '') == null ? 'Number' : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomActions(
        child: FilledButton(
          onPressed: _save,
          child: const Text('Save scoring system'),
        ),
      ),
    );
  }
}
