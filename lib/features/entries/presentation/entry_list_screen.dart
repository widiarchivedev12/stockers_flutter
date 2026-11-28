import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/database/app_database.dart';
import '../../../core/formatters/date_format.dart';
import '../../../core/formatters/qty_format.dart';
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
                  onSelected: (value) => setState(() => _periodId = value),
                ),
                _FilterMenu<int?>(
                  value: _itemId,
                  options: {
                    null: 'Semua barang',
                    for (final i in items) i.id: '${i.code} · ${i.name}',
                  },
                  onSelected: (value) => setState(() => _itemId = value),
                ),
                _FilterMenu<EntryType?>(
                  value: _type,
                  options: {
                    null: 'Semua jenis',
                    for (final t in EntryType.values) t: t.label,
                  },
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
                  ? const Center(child: Text('Tidak ada mutasi.'))
                  : ListView.separated(
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) =>
                          _EntryTile(detail: entries[index]),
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
  });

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
      builder: (context, controller, _) => ActionChip(
        avatar: const Icon(Icons.arrow_drop_down),
        label: Text(options[value] ?? options.values.first),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.detail});

  final EntryDetail detail;

  @override
  Widget build(BuildContext context) {
    final (:entry, :item, :period, :editable) = detail;
    final theme = Theme.of(context);
    final incoming = entry.type.isIncoming;

    return ListTile(
      title: Text('${item.code} · ${item.name}'),
      // Jumlah di baris sendiri agar muat saat teks diperbesar.
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            [
              '${formatDate(entry.date)} · ${entry.type.label}',
              ?entry.note,
            ].join('\n'),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            spacing: 8,
            children: [
              if (!editable)
                const Icon(
                  Icons.lock_outline,
                  size: 16,
                  semanticLabel: 'Terkunci',
                ),
              Flexible(
                child: Text(
                  '${incoming ? '+' : '−'}'
                  '${formatQty(entry.qtyIn + entry.qtyOut)} ${item.unit.name}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: incoming
                        ? theme.colorScheme.primary
                        : theme.colorScheme.error,
                  ),
                ),
              ),
            ],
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
