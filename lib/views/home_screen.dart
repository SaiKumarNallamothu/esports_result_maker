import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/ad_service.dart';
import '../data/game_info.dart';
import '../data/models.dart';
import '../data/pro_service.dart';
import '../theme/theme.dart';
import '../viewmodels/tournament_viewmodel.dart';
import '../widgets/ui_kit.dart';
import 'pro_screen.dart';
import 'scoring_presets_screen.dart';
import 'tournament/create_tournament_screen.dart';
import 'tournament/match_entry_screen.dart';
import 'tournament/result_table_screen.dart';
import 'tournament/team_management_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _game; // null shows every game

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  void _openFor(Tournament tournament, Widget screen) {
    context.read<TournamentViewModel>().setActiveTournament(tournament);
    _open(screen);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TournamentViewModel>();
    final all = viewModel.tournaments;
    final shown = _game == null
        ? all
        : all.where((t) => t.gameCategory == _game).toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader()),
            if (all.isNotEmpty) SliverToBoxAdapter(child: _buildFilters(all)),
            if (shown.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyState(anyGame: all.isEmpty),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.crossAxisExtent > 650;
                    Widget card(int i) => _TournamentCard(
                          tournament: shown[i],
                          onOpen: () =>
                              _openFor(shown[i], const TeamManagementScreen()),
                          onEnter: (match) => _openFor(
                            shown[i],
                            MatchEntryScreen(initialMatch: match),
                          ),
                          onResults: () =>
                              _openFor(shown[i], const ResultTableScreen()),
                          onRunAgain: () => _runAgain(viewModel, shown[i]),
                          onRename: () => _rename(viewModel, shown[i]),
                          onDuplicate: () =>
                              viewModel.duplicateTournament(shown[i]),
                          onDelete: () => _delete(viewModel, shown[i]),
                        );
                    if (!wide) {
                      return SliverList.separated(
                        itemCount: shown.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => card(i),
                      );
                    }
                    return SliverGrid.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 272,
                      ),
                      itemCount: shown.length,
                      itemBuilder: (_, i) => card(i),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: shown.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _open(const CreateTournamentScreen()),
              icon: const Icon(Icons.add),
              label: const Text('New tournament'),
            ),
      bottomNavigationBar: const BannerAdSlot(),
    );
  }

  Widget _buildHeader() {
    final isPro = context.watch<ProService>().isPro;
    return CustomPaint(
      painter: const SlashPainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/icon/app_icon.jpg',
                width: 44,
                height: 44,
                cacheWidth: 132,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Result Maker',
                style: AppText.cardTitle.copyWith(
                  fontSize: 30,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            IconButton(
              onPressed: () => _open(const ScoringPresetsScreen()),
              icon: const Icon(Icons.scoreboard_outlined),
              tooltip: 'Scoring systems',
            ),
            const SizedBox(width: 4),
            OutlinedButton(
              onPressed: () => _open(const ProScreen()),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.accent,
                minimumSize: const Size(48, 42),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: Text(isPro ? 'Pro' : 'Get Pro'),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(List<Tournament> all) {
    Widget chip(String? id, String label, int count) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: SelectTile(
            selected: _game == id,
            onTap: () => setState(() => _game = id),
            child: Text('$label  $count'),
          ),
        );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 12),
      child: Row(
        children: [
          chip(null, 'All', all.length),
          for (final game in GameInfo.all)
            chip(
              game.id,
              game.label,
              all.where((t) => t.gameCategory == game.id).length,
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({required bool anyGame}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 16, 32, 48),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.emoji_events, size: 72, color: AppColors.accent),
          const SizedBox(height: 20),
          Text(
            anyGame
                ? 'Run your first tournament'
                : 'No ${GameInfo.of(_game!).label} tournaments yet',
            textAlign: TextAlign.center,
            style: AppText.cardTitle,
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Text(
              'Add your teams, enter each match, and share a finished points table.',
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: AppColors.muted),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => _open(const CreateTournamentScreen()),
            icon: const Icon(Icons.add),
            label: const Text('New tournament'),
          ),
        ],
      ),
    );
  }

  Future<void> _runAgain(
    TournamentViewModel viewModel,
    Tournament tournament,
  ) async {
    await viewModel.runAgain(tournament);
    if (mounted) _open(const TeamManagementScreen());
  }

  Future<void> _rename(
    TournamentViewModel viewModel,
    Tournament tournament,
  ) async {
    final name = await askForText(
      context,
      title: 'Rename tournament',
      label: 'Tournament name',
      action: 'Save',
      initial: tournament.name,
    );
    if (name != null) await viewModel.renameTournament(tournament, name);
  }

  Future<void> _delete(
    TournamentViewModel viewModel,
    Tournament tournament,
  ) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Delete tournament?',
      message:
          '"${tournament.name}", its teams and all match results will be removed. This can\'t be undone.',
      action: 'Delete',
    );
    if (confirmed) await viewModel.deleteTournament(tournament.id);
  }
}

class _TournamentCard extends StatelessWidget {
  final Tournament tournament;
  final VoidCallback onOpen;
  final ValueChanged<int> onEnter;
  final VoidCallback onResults;
  final VoidCallback onRunAgain;
  final VoidCallback onRename;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  const _TournamentCard({
    required this.tournament,
    required this.onOpen,
    required this.onEnter,
    required this.onResults,
    required this.onRunAgain,
    required this.onRename,
    required this.onDuplicate,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final t = tournament;
    final played = t.playedCount;
    final next = t.nextMatch;

    return Panel(
      onTap: onOpen,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GameTag(t.gameCategory),
              const SizedBox(width: 10),
              Expanded(
                child: Text('${t.numberOfTeams} teams', style: AppText.small),
              ),
              PopupMenuButton<VoidCallback>(
                icon: const Icon(Icons.more_vert, color: AppColors.muted),
                tooltip: 'More options for ${t.name}',
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: onRunAgain,
                    child: const Text('Same teams, new day'),
                  ),
                  PopupMenuItem(value: onRename, child: const Text('Rename')),
                  PopupMenuItem(value: onDuplicate, child: const Text('Duplicate')),
                  PopupMenuItem(
                    value: onDelete,
                    child: Text(
                      'Delete',
                      style: AppText.body.copyWith(color: AppColors.danger),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Text(
            t.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.cardTitle,
          ),
          const SizedBox(height: 12),
          _buildLeader(context, played),
          const SizedBox(height: 14),
          MatchProgress(played: played, total: t.numberOfMatches),
          const SizedBox(height: 6),
          Text(
            next == null
                ? 'All ${t.numberOfMatches} matches played'
                : '$played of ${t.numberOfMatches} matches played',
            style: AppText.small,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              if (next == null) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: onRunAgain,
                    child: const Text('New day'),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              if (played > 0)
                Expanded(
                  child: next == null
                      ? FilledButton(
                          onPressed: onResults,
                          child: const Text('Share results'),
                        )
                      : OutlinedButton(
                          onPressed: onResults,
                          child: const Text('Results'),
                        ),
                ),
              if (played > 0 && next != null) const SizedBox(width: 10),
              if (next != null)
                Expanded(
                  child: FilledButton(
                    onPressed: () => onEnter(next),
                    child: Text('Enter match $next'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLeader(BuildContext context, int played) {
    if (played == 0) {
      return const SizedBox(
        height: 34,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text('No results yet', style: AppText.small),
        ),
      );
    }
    final leader =
        context.read<TournamentViewModel>().leaderboardFor(tournament).first;
    return Row(
      children: [
        TeamBadge.of(leader.team, size: 34),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            leader.team.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.name,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          tournament.isComplete ? 'Won with ' : 'Leads on ',
          style: AppText.small,
        ),
        Text('${leader.totalPoints}', style: AppText.number),
        const Text(' pts', style: AppText.small),
      ],
    );
  }
}
