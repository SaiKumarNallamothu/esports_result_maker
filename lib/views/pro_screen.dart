import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/pro_service.dart';
import '../theme/theme.dart';
import '../widgets/ui_kit.dart';
import 'brand_screen.dart';
import 'templates/board_data.dart';
import 'templates/board_template.dart';

/// Sells Pro, and becomes the place to manage it once bought.
class ProScreen extends StatefulWidget {
  /// Table to show in the premium designs. Falls back to a sample.
  final BoardData? preview;

  /// Design the user was trying to share, shown first.
  final BoardTemplate? wanted;
  const ProScreen({super.key, this.preview, this.wanted});

  @override
  State<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends State<ProScreen> {
  String _selected = ProStore.yearlyId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProService>()
        ..refresh()
        ..loadPlans();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pro = context.watch<ProService>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pro'),
        actions: [
          if (!pro.isPro)
            TextButton(onPressed: pro.restore, child: const Text('Restore')),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: LayoutBuilder(
            builder: (_, box) => ListView(
              padding: const EdgeInsets.only(bottom: 20),
              children: [
                // Short phones get smaller designs, so both plans stay in view.
                _buildDesigns((box.maxHeight - 345).clamp(130, 224)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: pro.isPro ? _buildOwned() : _buildOffer(pro),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar:
          pro.isPro || pro.notSoldHere ? null : _buildCheckout(pro),
    );
  }

  Widget _buildDesigns(double height) {
    final data = (widget.preview ?? BoardData.sample).preview(12);
    final wanted = widget.wanted;
    final designs = [
      if (wanted != null && !wanted.isFree) wanted,
      ...BoardTemplate.all.where((t) => !t.isFree && t.id != wanted?.id),
    ];
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        itemCount: designs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) => Semantics(
          label: '${designs[i].name} design',
          excludeSemantics: true,
          child: SizedBox(
            width: height * 0.72,
            child: ClipRect(
              child: RepaintBoundary(
                child: FittedBox(
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  child: designs[i].build(data),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildOffer(ProService pro) {
    return [
      const Text('Post tables under your own name', style: AppText.cardTitle),
      const SizedBox(height: 14),
      for (final benefit in [
        'All ${BoardTemplate.all.length} table designs',
        'Your logo and name on every table',
        'No ads',
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(Icons.check, size: 20, color: AppColors.accent),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(benefit, style: AppText.body)),
            ],
          ),
        ),
      const SizedBox(height: 14),
      ..._buildPlans(pro),
    ];
  }

  List<Widget> _buildPlans(ProService pro) {
    final yearly = pro.yearly;
    final monthly = pro.monthly;
    if (yearly == null && monthly == null) {
      if (pro.loadingPlans) {
        return const [
          Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        ];
      }
      return [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pro.notSoldHere
                    ? 'Pro isn\'t available in your country yet. You can keep using the free version.'
                    : 'Prices couldn\'t be loaded from Google Play. Check your connection and that you\'re signed in to the Play Store.',
                style: AppText.body,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: pro.loadPlans,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ];
    }

    String? yearlyNote;
    if (yearly != null && monthly != null && monthly.rawPrice > 0) {
      final perMonth = yearly.rawPrice / 12;
      final saving = (100 * (1 - perMonth / monthly.rawPrice)).floor();
      if (saving > 0) {
        yearlyNote =
            'About ${yearly.currencySymbol}${perMonth < 10 ? perMonth.toStringAsFixed(2) : perMonth.round()} a month. Save $saving%.';
      }
    }
    return [
      if (yearly != null) _plan(yearly, 'Yearly', 'a year', yearlyNote),
      if (yearly != null && monthly != null) const SizedBox(height: 10),
      if (monthly != null) _plan(monthly, 'Monthly', 'a month', null),
    ];
  }

  Widget _plan(ProPlan plan, String title, String period, String? note) {
    final selected = plan.id == _chosen(context.read<ProService>())?.id;
    final color = SelectTile.foreground(selected);
    return SelectTile(
      selected: selected,
      onTap: () => setState(() => _selected = plan.id),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 20)),
                if (note != null)
                  Text(
                    note,
                    style: AppText.small.copyWith(
                      color: selected ? color : AppColors.success,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(plan.price, style: AppText.number.copyWith(color: color)),
              Text(
                period,
                style: AppText.small.copyWith(
                  color: selected ? color : AppColors.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  ProPlan? _chosen(ProService pro) => _selected == ProStore.monthlyId
      ? pro.monthly ?? pro.yearly
      : pro.yearly ?? pro.monthly;

  Widget _buildCheckout(ProService pro) {
    final plan = _chosen(pro);
    final period = plan?.id == ProStore.monthlyId ? 'month' : 'year';
    return BottomActions(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pro.message != null) ...[
            Text(
              pro.message!,
              textAlign: TextAlign.center,
              style: AppText.body,
            ),
            const SizedBox(height: 10),
          ],
          FilledButton(
            onPressed: plan == null || pro.buying ? null : () => pro.buy(plan),
            child: Text(
              pro.buying
                  ? 'Waiting for Google Play'
                  : plan == null
                  ? 'Subscribe'
                  : 'Subscribe for ${plan.price} a $period',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            plan == null
                ? 'The app works without Pro.'
                : 'Renews at ${plan.price} every $period until you cancel. Cancel any time in Google Play. The app works without Pro.',
            textAlign: TextAlign.center,
            style: AppText.small,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildOwned() {
    return [
      const Text('You have Pro', style: AppText.cardTitle),
      const SizedBox(height: 6),
      Text(
        'Every design is unlocked and ads are off.',
        style: AppText.body.copyWith(color: AppColors.muted),
      ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BrandScreen()),
        ),
        child: const Text('Set up your brand'),
      ),
      const SizedBox(height: 10),
      OutlinedButton(
        onPressed: _manage,
        child: const Text('Manage or cancel in Google Play'),
      ),
    ];
  }

  Future<void> _manage() async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(
          'https://play.google.com/store/account/subscriptions?package=com.saprainnovations.esports_result_maker',
        ),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {}
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Couldn\'t open Google Play. Go to Play Store, then Payments and subscriptions.',
          ),
        ),
      );
    }
  }
}
