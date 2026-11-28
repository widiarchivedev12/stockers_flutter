import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../period/domain/period.dart';
import '../../period/presentation/period_providers.dart';
import 'entry_form.dart';
import 'entry_providers.dart';

/// Tab Input: tambah mutasi pada periode yang terbuka.
class EntryFormScreen extends ConsumerWidget {
  const EntryFormScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periods = ref.watch(periodsProvider).value;
    final active = periods
        ?.where((p) => p.status == PeriodStatus.open)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Input Mutasi')),
      body: periods == null
          ? const Center(child: CircularProgressIndicator())
          : active == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Buka periode dulu sebelum mencatat mutasi.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.go(Routes.period),
                      child: const Text('Ke Periode'),
                    ),
                  ],
                ),
              ),
            )
          : EntryForm(
              // Isian direset saat periode berganti.
              key: ValueKey(active.id),
              period: active,
              isFirstPeriod: periods.length == 1,
            ),
    );
  }
}

class EntryEditScreen extends ConsumerWidget {
  const EntryEditScreen({super.key, required this.entryId});

  final int entryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periods = ref.watch(periodsProvider).value;
    final entry = ref.watch(entryProvider(entryId));
    final detail = entry.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Mutasi')),
      body: entry.isLoading || periods == null
          ? const Center(child: CircularProgressIndicator())
          : detail == null || !detail.editable
          ? const Center(child: Text('Mutasi ini tidak bisa diubah.'))
          : EntryForm(
              period: detail.period,
              isFirstPeriod: periods.length == 1,
              existing: detail,
            ),
    );
  }
}
