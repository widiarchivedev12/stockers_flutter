import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../core/database/app_database.dart';
import '../../../core/formatters/date_format.dart';
import '../../../core/formatters/qty_format.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/item_row.dart';
import '../../period/domain/period.dart';
import '../../period/presentation/period_providers.dart';
import '../../report/data/excel_export.dart';
import '../../report/presentation/file_share.dart';
import '../data/entries_dao.dart';
import '../domain/entry_filter.dart';
import '../domain/entry_type.dart';
import 'entry_providers.dart';

/// Nilai khusus untuk "semua periode"; id database selalu positif.
const _allPeriods = 0;

class EntryListScreen extends ConsumerStatefulWidget {
  const EntryListScreen({super.key});

  @override
  ConsumerState<EntryListScreen> createState() => _EntryListScreenState();
}

class _EntryListScreenState extends ConsumerState<EntryListScreen> {
  final _search = TextEditingController();

  /// `null` berarti mengikuti periode terbaru.
  int? _periodId;
  int? _itemId;
  EntryType? _type;
  var _sort = EntrySort.newest;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final periods = ref.watch(periodsProvider).value ?? const <Period>[];
    final items = ref.watch(itemsProvider).value ?? const <Item>[];
    final periodId = _periodId ?? periods.firstOrNull?.id ?? _allPeriods;
    final list = ref.watch(
      entryListProvider((
        periodId: periodId == _allPeriods ? null : periodId,
        itemId: _itemId,
        type: _type,
        search: _search.text,
        sort: _sort,
      )),
    );

    final shown = list.value ?? const <EntryDetail>[];
    final periodLabel = periods
        .where((p) => p.id == periodId)
        .firstOrNull
        ?.label;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mutasi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: 'Export Excel',
            // Isi file mengikuti filter dan urutan yang sedang tampil.
            onPressed: shown.isEmpty
                ? null
                : () => exportWorkbook(
                    context,
                    ref,
                    'mutasi-stok-${periodLabel ?? 'semua'}.xlsx',
                    () => buildEntriesWorkbook(shown),
                  ),
          ),
          PopupMenuButton<EntrySort>(
            icon: const Icon(Icons.sort),
            tooltip: 'Urutkan',
            initialValue: _sort,
            onSelected: (value) => setState(() => _sort = value),
            itemBuilder: (context) => [
              for (final sort in EntrySort.values)
                PopupMenuItem(value: sort, child: Text(sort.label)),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: 'Cari kode, nama, atau catatan',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Hapus pencarian',
                        onPressed: () => setState(_search.clear),
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              spacing: 8,
              children: [
                _FilterMenu<int>(
                  value: periodId,
                  options: {
                    _allPeriods: 'Semua periode',
                    for (final p in periods) p.id: formatPeriodLabel(p.label),
                  },
                  highlighted: periodId != _allPeriods,
                  onSelected: (value) => setState(() => _periodId = value),
                ),
                _FilterMenu<int?>(
                  value: _itemId,
                  options: {
                    null: 'Semua barang',
                    for (final i in items) i.id: '${i.code} · ${i.name}',
                  },
                  highlighted: _itemId != null,
                  onSelected: (value) => setState(() => _itemId = value),
                ),
                _FilterMenu<EntryType?>(
                  value: _type,
                  options: {
                    null: 'Semua jenis',
                    for (final t in EntryType.values) t: t.label,
                  },
                  highlighted: _type != null,
                  onSelected: (value) => setState(() => _type = value),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: list.when(
              // Daftar lama tetap tampil selagi filter baru dimuat.
              skipLoadingOnReload: true,
              data: (entries) => entries.isEmpty
                  ? const EmptyState(
                      icon: Icons.swap_vert,
                      message: 'Tidak ada mutasi.',
                    )
                  : _EntryGroups(
                      entries: entries,
                      byDate:
                          _sort == EntrySort.newest ||
                          _sort == EntrySort.oldest,
                    ),
              error: (error, _) =>
                  Center(child: Text('Gagal memuat mutasi: $error')),
              loading: () => const Center(child: CircularProgressIndicator()),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterMenu<T> extends StatelessWidget {
  const _FilterMenu({
    required this.value,
    required this.options,
    required this.onSelected,
    required this.highlighted,
  });

  /// Saringan yang sedang aktif tampil gelap.
  final bool highlighted;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: [
        for (final MapEntry(:key, value: label) in options.entries)
          MenuItemButton(onPressed: () => onSelected(key), child: Text(label)),
      ],
      builder: (context, controller, _) {
        final colors = AppColors.of(context);
        final color = highlighted ? colors.onHero : null;
        return ActionChip(
          backgroundColor: highlighted ? colors.hero : null,
          avatar: Icon(Icons.arrow_drop_down, color: color),
          label: Text(
            options[value] ?? options.values.first,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
        );
      },
    );
  }
}

/// Daftar mutasi dalam kartu; dikelompokkan per tanggal bila urut tanggal.
class _EntryGroups extends StatelessWidget {
  const _EntryGroups({required this.entries, required this.byDate});

  final List<EntryDetail> entries;
  final bool byDate;

  @override
  Widget build(BuildContext context) {
    final groups = <List<EntryDetail>>[];
    for (final detail in entries) {
      if (groups.isEmpty ||
          (byDate && groups.last.first.entry.date != detail.entry.date)) {
        groups.add([]);
      }
      groups.last.add(detail);
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      itemCount: groups.length,
      itemBuilder: (context, index) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (byDate)
            SectionTitle(formatDate(groups[index].first.entry.date))
          else
            const SizedBox(height: 8),
          CardList(
            children: [
              for (final detail in groups[index])
                _EntryTile(detail: detail, showDate: !byDate),
            ],
          ),
        ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.detail, required this.showDate});

  final EntryDetail detail;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final (:entry, :item, :period, :editable) = detail;
    final theme = Theme.of(context);
    final incoming = entry.type.isIncoming;

    return ItemRow(
      title: item.name,
      subtitle: [
        [
          if (showDate) formatDate(entry.date),
          item.code,
          entry.type.label,
        ].join(' · '),
        ?entry.note,
      ].join('\n'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (!editable)
            Icon(
              Icons.lock_outline,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant,
              semanticLabel: 'Terkunci',
            ),
          Flexible(
            child: Quantity(
              '${incoming ? '+' : '−'}'
              '${formatQty(entry.qtyIn + entry.qtyOut)}',
              item.unit.name,
              style: theme.textTheme.titleMedium!.copyWith(
                color: incoming
                    ? AppColors.of(context).incoming
                    : theme.colorScheme.error,
              ),
            ),
          ),
        ],
      ),
      onTap: () {
        if (editable) {
          context.push(Routes.editEntry(entry.id));
          return;
        }
        // Pesan ini tidak perlu antre di belakang SnackBar lain.
        final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              period.status == PeriodStatus.closed
                  ? 'Periode sudah ditutup, mutasi hanya bisa dilihat.'
                  : 'Opening Stock hasil carry-over tidak bisa diubah.',
            ),
          ),
        );
      },
    );
  }
}
