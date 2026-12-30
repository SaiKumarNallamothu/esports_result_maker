import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/game_info.dart';
import '../../data/models.dart';
import '../../theme/theme.dart';
import '../../viewmodels/tournament_viewmodel.dart';
import '../../widgets/ui_kit.dart';
import 'finishing_order_sheet.dart';
import 'result_table_screen.dart';

class MatchEntryScreen extends StatefulWidget {
  /// Match to open. Defaults to the first one without results.
  final int? initialMatch;
  const MatchEntryScreen({super.key, this.initialMatch});

  @override
  State<MatchEntryScreen> createState() => _MatchEntryScreenState();
}

/// What has been typed for one team.
class _Entry {
  int? placement;
  final TextEditingController kills;
  final TextEditingController bonus;
  final TextEditingController penalty;
  bool expanded;

  _Entry(MatchResult? result)
      : placement = (result?.placement ?? 0) == 0 ? null : result!.placement,
        kills = TextEditingController(text: '${result?.finishes ?? 0}'),
        bonus = TextEditingController(text: '${result?.bonusPoints ?? 0}'),
        penalty = TextEditingController(text: '${result?.penaltyPoints ?? 0}'),
        expanded =
            (result?.bonusPoints ?? 0) > 0 || (result?.penaltyPoints ?? 0) > 0;

  static int _read(TextEditingController c) =>
      (int.tryParse(c.text.trim()) ?? 0).clamp(0, 999);

  int get killCount => _read(kills);
  int get bonusPoints => _read(bonus);
  int get penaltyPoints => _read(penalty);

  void dispose() {
    kills.dispose();
    bonus.dispose();
    penalty.dispose();
  }
}

class _MatchEntryScreenState extends State<MatchEntryScreen> {
  late int _match;
  Map<String, _Entry> _entries = {};
  bool _dirty = false;

  TournamentViewModel get _viewModel => context.read<TournamentViewModel>();

  @override
  void initState() {
    super.initState();
    final tournament = _viewModel.activeTournament;
    _match = widget.initialMatch ?? tournament?.nextMatch ?? 1;
    _load();
  }

  @override
  void dispose() {
    for (final entry in _entries.values) {
      entry.dispose();
    }
    super.dispose();
  }

  void _load() {
    final old = _entries;
    final tournament = _viewModel.activeTournament;
    if (tournament == null) return;
    final results = {
      for (final r in tournament.matchAt(_match)?.results ?? <MatchResult>[])
        r.teamId: r,
    };
    _entries = {
      for (final team in tournament.teamsInMatch(_match))
        team.id: _Entry(results[team.id]),
    };
    _dirty = false;
    // The old fields are still on screen until the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final entry in old.values) {
        entry.dispose();
      }
    });
  }

  void _changed() => setState(() => _dirty = true);

  int _points(PointSystem system, _Entry e) =>
      (system.positionPoints[e.placement] ?? 0) +
      e.killCount * system.finishPoints +
      e.bonusPoints -
      e.penaltyPoints;

  /// Two teams share a position. Only possible in results saved before the
  /// position picker started swapping.
  bool get _hasDuplicates {
    final placed = _entries.values.map((e) => e.placement).nonNulls.toList();
    return placed.toSet().length != placed.length;
  }

  bool _save() {
    if (_hasDuplicates) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Two teams have the same position. Fix that, then save.'),
        ),
      );
      return false;
    }
    final tournament = _viewModel.activeTournament!;
    _viewModel.updateMatchResults(_match, [
      for (final team in tournament.teams)
        MatchResult(
          teamId: team.id,
          placement: _entries[team.id]?.placement ?? 0,
          finishes: _entries[team.id]?.killCount ?? 0,
          bonusPoints: _entries[team.id]?.bonusPoints ?? 0,
          penaltyPoints: _entries[team.id]?.penaltyPoints ?? 0,
        ),
    ]);
    _dirty = false;
    return true;
  }

  /// Returns true when it is safe to leave the current match.
  Future<bool> _resolveUnsaved() async {
    if (!_dirty) return true;
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Save match $_match?'),
        content: const Text('You have changes that aren\'t saved yet.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Discard'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (save == null || !mounted) return false;
    return save ? _save() : true;
  }

  Future<void> _switchTo(int match) async {
    if (match == _match || !await _resolveUnsaved() || !mounted) return;
    setState(() {
      _match = match;
      _load();
    });
  }

  void _saveAndShow() {
    if (!_save()) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => ResultTableScreen(initialMatch: _match)),
    );
  }

  Future<void> _tapInOrder(List<Team> teams) async {
    final placed = teams.where((t) => _entries[t.id]!.placement != null).toList()
      ..sort((a, b) =>
          _entries[a.id]!.placement!.compareTo(_entries[b.id]!.placement!));
    // Carry on from what is there only if it runs 1, 2, 3 without gaps.
    final unbroken = [
      for (final (i, t) in placed.indexed) _entries[t.id]!.placement == i + 1,
    ].every((ok) => ok);
    final order = await showAppSheet<List<String>>(
      context,
      title: 'Finishing order',
      builder: (_) => FinishingOrderSheet(
        teams: teams,
        initial: unbroken ? [for (final t in placed) t.id] : const [],
      ),
    );
    if (order == null || !mounted) return;
    for (final t in teams) {
      final place = order.indexOf(t.id) + 1;
      _entries[t.id]!.placement = place == 0 ? null : place;
    }
    _changed();
  }

  Future<void> _pickPosition(List<Team> teams, Team team) async {
    final entry = _entries[team.id]!;
    final holders = {
      for (final t in teams)
        if (_entries[t.id]!.placement != null) _entries[t.id]!.placement!: t,
    };
    // 0 clears the position; dismissing the sheet returns null.
    final picked = await showAppSheet<int>(
      context,
      title: 'Where did ${team.name} finish?',
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GridView.count(
            crossAxisCount: 5,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.05,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (var place = 1; place <= teams.length; place++)
                _positionTile(context, place, holders[place], team),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            entry.placement == null
                ? 'Picking a taken position clears it from the other team.'
                : 'Picking a taken position swaps the two teams.',
            style: AppText.small,
          ),
          if (entry.placement != null)
            TextButton(
              onPressed: () => Navigator.pop(context, 0),
              child: const Text('Clear position'),
            ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    final other = holders[picked];
    if (other != null && other.id != team.id) {
      _entries[other.id]!.placement = entry.placement;
    }
    entry.placement = picked == 0 ? null : picked;
    _changed();
  }

  Widget _positionTile(BuildContext context, int place, Team? holder, Team team) {
    final mine = holder?.id == team.id;
    return SelectTile(
      selected: mine,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      semanticLabel:
          holder == null ? 'Position $place' : 'Position $place, ${holder.name}',
      onTap: () => Navigator.pop(context, place),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$place',
            textAlign: TextAlign.center,
            style: AppText.number.copyWith(
              color: mine
                  ? AppColors.onAccent
                  : holder == null
                      ? AppColors.text
                      : AppColors.muted,
            ),
          ),
          if (holder != null)
            Text(
              holder.name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.small.copyWith(
                fontSize: 11,
                color: mine ? AppColors.onAccent : AppColors.muted,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tournament = context.watch<TournamentViewModel>().activeTournament;
    if (tournament == null) {
      return const Scaffold(
        body: Center(child: Text('No tournament is open.')),
      );
    }
    final teams = tournament
        .teamsInMatch(_match)
        .where((t) => _entries.containsKey(t.id))
        .toList();
    final placed = teams.where((t) => _entries[t.id]!.placement != null).length;
    final groups =
        tournament.hasGroups ? tournament.matchAt(_match)?.playingGroups : null;

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _resolveUnsaved() && mounted) {
          setState(() => _dirty = false);
          // canPop updates on the next frame.
          WidgetsBinding.instance.addPostFrameCallback((_) => navigator.pop());
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Enter results')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                _buildMatchPicker(tournament),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          [
                            if (groups != null) groups.join(' vs '),
                            '$placed of ${teams.length} placed',
                          ].join('\n'),
                          style: AppText.small.copyWith(
                            color: placed == teams.length
                                ? AppColors.success
                                : AppColors.muted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed:
                            teams.isEmpty ? null : () => _tapInOrder(teams),
                        icon: const Icon(Icons.format_list_numbered, size: 20),
                        label: const Text('Tap finishing order'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: teams.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text(
                              'No teams in these groups yet. Assign teams first.',
                              textAlign: TextAlign.center,
                              style: AppText.body,
                            ),
                          ),
                        )
                      : ListView.separated(
                          key: ValueKey(_match),
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: teams.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, i) =>
                              _buildTeam(tournament, teams, teams[i]),
                        ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: BottomActions(
          child: FilledButton(
            onPressed: teams.isEmpty ? null : _saveAndShow,
            child: const Text('Save and see table'),
          ),
        ),
      ),
    );
  }

  Widget _buildMatchPicker(Tournament tournament) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 10),
      child: Row(
        children: [
          for (final number in tournament.matchNumbers)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: StartInView(
                enabled: number == _match,
                child: _matchTile(tournament, number),
              ),
            ),
        ],
      ),
    );
  }

  Widget _matchTile(Tournament tournament, int number) {
    final selected = number == _match;
    final done = tournament.isPlayed(number);
    return SelectTile(
      selected: selected,
      onTap: () => _switchTo(number),
      semanticLabel: 'Match $number${done ? ', saved' : ''}',
      child: Row(
        children: [
          Text('Match $number'),
          if (done) ...[
            const SizedBox(width: 6),
            Icon(
              Icons.check,
              size: 16,
              color: selected ? AppColors.onAccent : AppColors.success,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTeam(Tournament tournament, List<Team> teams, Team team) {
    final entry = _entries[team.id]!;
    final game = GameInfo.of(tournament.gameCategory);
    final placement = entry.placement;

    return Panel(
      cut: 10,
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: placement == null
                    ? 'Set position for ${team.name}'
                    : '${team.name} finished $placement. Change position',
                excludeSemantics: true,
                child: Material(
                  color: placement == null
                      ? AppColors.raised
                      : placement == 1
                          ? AppColors.accent
                          : AppColors.line,
                  shape: cutCorner(
                    8,
                    color: placement == null ? AppColors.muted : null,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _pickPosition(teams, team),
                    child: SizedBox.square(
                      dimension: 50,
                      child: Center(
                        child: Text(
                          placement == null ? 'Pos.' : '$placement',
                          style: placement == null
                              ? AppText.small.copyWith(color: AppColors.text)
                              : AppText.number.copyWith(
                                  fontSize: 26,
                                  color: placement == 1
                                      ? AppColors.onAccent
                                      : AppColors.text,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TeamName(team.name),
                    Text(
                      '${_points(tournament.pointSystem, entry)} pts',
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Column(
                children: [
                  Text(game.killsLabel, style: AppText.small.copyWith(fontSize: 12)),
                  const SizedBox(height: 2),
                  CountField(
                    controller: entry.kills,
                    label: '${game.killsLabel} for ${team.name}',
                    buttonSize: 40,
                    onChanged: (_) => _changed(),
                  ),
                ],
              ),
              IconButton(
                icon: Icon(
                  entry.expanded ? Icons.expand_less : Icons.expand_more,
                ),
                color: AppColors.muted,
                tooltip: 'Bonus and penalty',
                constraints: const BoxConstraints.tightFor(width: 36, height: 48),
                // Without this the button is padded back out to 48 wide, and
                // on a narrow phone that width comes out of the team's name.
                style: IconButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                padding: EdgeInsets.zero,
                onPressed: () =>
                    setState(() => entry.expanded = !entry.expanded),
              ),
            ],
          ),
          if (entry.expanded) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                for (final (label, controller) in [
                  ('Bonus', entry.bonus),
                  ('Penalty', entry.penalty),
                ])
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '$label points',
                          style: AppText.small.copyWith(fontSize: 12),
                        ),
                        const SizedBox(height: 2),
                        CountField(
                          controller: controller,
                          label: '$label points for ${team.name}',
                          onChanged: (_) => _changed(),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A team's name on up to two lines. A word too long for the column is drawn
/// smaller, down to [_smallest] of full size, instead of being split in the
/// middle.
class _TeamName extends StatelessWidget {
  final String name;
  const _TeamName(this.name);

  static final _style = AppText.name.copyWith(height: 1);
  static const _smallest = 0.7;

  @override
  Widget build(BuildContext context) {
    // Measured exactly as it will be drawn: the theme adds letter spacing.
    final drawn = DefaultTextStyle.of(context).style.merge(_style);
    final words = name.trim().split(RegExp(r'\s+'));
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    double widestWord(double fontSize) {
      var widest = 0.0;
      for (final word in words) {
        painter
          ..text = TextSpan(text: word, style: drawn.copyWith(fontSize: fontSize))
          ..layout();
        widest = max(widest, painter.width);
      }
      return widest;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final full = _style.fontSize!;
        var size = full;
        // Letter spacing doesn't shrink with the font, so one step can fall
        // just short of fitting.
        for (var step = 0; step < 3 && size > full * _smallest; step++) {
          final widest = widestWord(size);
          if (widest <= constraints.maxWidth) break;
          size = max(full * _smallest, size * constraints.maxWidth / widest * 0.99);
        }
        return Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: _style.copyWith(fontSize: size),
        );
      },
    );
  }
}
