import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/brand.dart';
import '../data/logo_picker.dart';
import '../theme/theme.dart';
import '../viewmodels/tournament_viewmodel.dart';
import '../widgets/ui_kit.dart';

/// The organizer's name and logo for the foot of every table.
class BrandScreen extends StatefulWidget {
  const BrandScreen({super.key});

  @override
  State<BrandScreen> createState() => _BrandScreenState();
}

class _BrandScreenState extends State<BrandScreen> {
  late final TextEditingController _name;
  late final TextEditingController _line;
  String? _logo;

  @override
  void initState() {
    super.initState();
    final brand = context.read<TournamentViewModel>().brand;
    _name = TextEditingController(text: brand.name);
    _line = TextEditingController(text: brand.line);
    _logo = brand.logoPath;
  }

  @override
  void dispose() {
    _name.dispose();
    _line.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final path = await pickLogo();
      if (path != null && mounted) setState(() => _logo = path);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('That picture couldn\'t be opened. Try another.')),
      );
    }
  }

  Future<void> _save() async {
    await context.read<TournamentViewModel>().saveBrand(
          Brand(
            name: _name.text.trim(),
            line: _line.text.trim(),
            logoPath: _logo,
          ),
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final logo = _logo;
    return Scaffold(
      appBar: AppBar(title: const Text('Your brand')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'Shown at the bottom of every table you share.',
                style: AppText.body.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  if (logo != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        File(logo),
                        width: 72,
                        height: 72,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) =>
                            const SizedBox.square(dimension: 72),
                      ),
                    ),
                    const SizedBox(width: 14),
                  ],
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _pick,
                      child: Text(logo == null ? 'Add logo' : 'Change logo'),
                    ),
                  ),
                  if (logo != null)
                    TextButton(
                      onPressed: () => setState(() => _logo = null),
                      child: const Text('Remove'),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _name,
                maxLength: 28,
                style: AppText.body,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Organizer name',
                  hintText: 'Night Owl Esports',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _line,
                maxLength: 40,
                style: AppText.body,
                decoration: const InputDecoration(
                  labelText: 'Handle or sponsor (optional)',
                  hintText: '@nightowlesports',
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomActions(
        child: FilledButton(onPressed: _save, child: const Text('Save brand')),
      ),
    );
  }
}
