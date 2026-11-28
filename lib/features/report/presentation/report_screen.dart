import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/database/app_database.dart';
import '../../../core/formatters/qty_format.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/item_row.dart';
import '../../../shared/widgets/period_dropdown.dart';
import '../../items/domain/item.dart';
import '../../period/data/periods_dao.dart';
import '../../period/presentation/period_providers.dart';
import '../data/excel_export.dart';
import 'file_share.dart';

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  /// `null` berarti mengikuti periode terbaru.
  int? _periodId;

  @override
  Widget build(BuildContext context) {
    final periods = ref.watch(periodsProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Laporan')),
      body: periods == null
          ? const Center(child: CircularProgressIndicator())
          : periods.isEmpty
          ? const EmptyState(message: 'Belum ada periode.')
          : _report(periods),
    );
  }

  Widget _report(List<Period> periods) {
    final period = periods.firstWhere(
      (p) => p.id == _periodId,
      orElse: () => periods.first,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        PeriodDropdown(
          periods: periods,
          value: period.id,
          onChanged: (value) => setState(() => _periodId = value),
        ),
        const SizedBox(height: 16),
        ...ref
            .watch(summariesProvider(period.id))
            .when(
              data: (summaries) => summaries.isEmpty
                  ? const [Text('Tidak ada mutasi pada periode ini.')]
                  : _content(period, summaries),
              error: (error, _) => [Text('Gagal memuat laporan: $error')],
              loading: () => const [Center(child: CircularProgressIndicator())],
            ),
      ],
    );
  }

  List<Widget> _content(Period period, List<ItemSummary> summaries) {
    return [
      FilledButton.icon(
        onPressed: () => exportWorkbook(
          context,
          ref,
          'laporan-${period.label}.xlsx',
          () => buildReportWorkbook(summaries),
        ),
        icon: const Icon(Icons.ios_share),
        label: const Text('Export Excel'),
      ),
      const SizedBox(height: 16),
      // Total dipisah per satuan: kg dan pcs tidak bisa dijumlah.
      for (final unit in ItemUnit.values)
        if (summaries.any((s) => s.item.unit == unit))
          _FiguresCard(
            title: 'Total ${unit.name}',
            summaries: summaries.where((s) => s.item.unit == unit),
          ),
      const SectionTitle('Per barang'),
      for (final s in summaries)
        _FiguresCard(
          title: '${s.item.code} · ${s.item.name}',
          summaries: [s],
          unit: s.item.unit,
          onTap: () =>
              context.push(Routes.stockCard(s.item.code, periodId: period.id)),
        ),
    ];
  }
}

class _FiguresCard extends StatelessWidget {
  const _FiguresCard({
    required this.title,
    required this.summaries,
    this.unit,
    this.onTap,
  });

  final String title;

  /// Dijumlahkan; harus bersatuan sama.
  final Iterable<ItemSummary> summaries;
  final ItemUnit? unit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    int sum(int Function(ItemSummary s) value) =>
        summaries.fold(0, (total, s) => total + value(s));
    final figures = {
      'Stok awal': sum((s) => s.opening),
      'Masuk': sum((s) => s.incoming),
      'Keluar': sum((s) => s.outgoing),
      'Saldo akhir': sum((s) => s.closing),
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(
                unit == null ? title : '$title (${unit!.name})',
                style: theme.textTheme.titleSmall,
              ),
              for (final MapEntry(key: label, :value) in figures.entries) ...[
                // Saldo akhir adalah angka yang dicari, jadi dipisah.
                if (label == 'Saldo akhir') const Divider(),
                // Angka turun ke baris berikut bila tidak muat.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      formatQty(value),
                      style: label == 'Saldo akhir'
                          ? theme.textTheme.titleLarge
                          : theme.textTheme.titleSmall,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
