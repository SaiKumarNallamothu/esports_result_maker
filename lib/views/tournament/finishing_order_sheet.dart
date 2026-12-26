import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../../theme/theme.dart';
import '../../widgets/ui_kit.dart';

/// Tap teams from first place down: one tap a team. Pops the ordered IDs.
class FinishingOrderSheet extends StatefulWidget {
  final List<Team> teams;

  /// Teams already placed, best first.
  final List<String> initial;
  const FinishingOrderSheet({
    super.key,
    required this.teams,
    required this.initial,
  });

  @override
  State<FinishingOrderSheet> createState() => _FinishingOrderSheetState();
}

class _FinishingOrderSheetState extends State<FinishingOrderSheet> {
  late final List<String> _order = List.of(widget.initial);

  void _toggle(String id) => setState(() {
        if (!_order.remove(id)) _order.add(id);
      });

  @override
  Widget build(BuildContext context) {
    final done = _order.length == widget.teams.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          done
              ? 'Everyone is placed.'
              : 'Tap the team in position ${_order.length + 1}. Tap a placed team to take it out.',
          style: AppText.body.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisExtent: 50,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: widget.teams.length,
          itemBuilder: (_, i) {
            final team = widget.teams[i];
            final place = _order.indexOf(team.id) + 1;
            final placed = place > 0;
            return SelectTile(
              selected: placed,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              semanticLabel: placed
                  ? '${team.name}, position $place'
                  : '${team.name}, not placed',
              onTap: () => _toggle(team.id),
              child: Row(
                children: [
                  SizedBox(
                    width: 30,
                    child: placed
                        ? Text(
                            '$place',
                            style: AppText.number.copyWith(
                              color: AppColors.onAccent,
                            ),
                          )
                        : TeamBadge.of(team, size: 24),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      team.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.pop(context, _order),
          child: const Text('Use this order'),
        ),
      ],
    );
  }
}
