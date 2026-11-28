import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/formatters/date_format.dart';
import '../../../core/formatters/qty_format.dart';
import '../../items/domain/item.dart';
import '../../items/domain/item_code.dart';
import '../../period/domain/period_rules.dart';
import '../data/entries_dao.dart';
import '../domain/entry_rules.dart';
import '../domain/entry_type.dart';
import '../domain/stock_balance.dart';
import 'entry_providers.dart';

/// Form tambah mutasi, atau ubah bila [existing] diisi.
class EntryForm extends ConsumerStatefulWidget {
  const EntryForm({
    super.key,
    required this.period,
    required this.isFirstPeriod,
    this.existing,
  });

  /// Periode yang sedang terbuka.
  final Period period;
  final bool isFirstPeriod;
  final EntryDetail? existing;

  @override
  ConsumerState<EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends ConsumerState<EntryForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  late final _qty = TextEditingController(
    text: widget.existing == null
        ? ''
        : formatQty(
            widget.existing!.entry.qtyIn + widget.existing!.entry.qtyOut,
          ),
  );
  late final _note = TextEditingController(
    text: widget.existing?.entry.note ?? '',
  );

  /// `null` berarti membuat barang baru.
  late int? _itemId = widget.existing?.item.id;
  late var _type = widget.existing?.entry.type ?? EntryType.productionIn;
  late DateTime? _date = widget.existing?.entry.date;
  var _category = ItemCategory.greenBean;
  var _variety = ItemVariety.arabica;
  var _unit = ItemUnit.kg;

  /// Satuan ketik untuk barang kg; yang disimpan tetap kg.
  var _inGrams = false;
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    _note.dispose();
    super.dispose();
  }

  List<EntryType> get _types => [
    for (final type in EntryType.values)
      if (type != EntryType.opening || widget.isFirstPeriod) type,
  ];

  EntryType get _effectiveType =>
      _types.contains(_type) ? _type : EntryType.productionIn;

  DateTime get _effectiveDate => _effectiveType == EntryType.opening
      ? widget.period.startDate
      : clampToPeriod(_date ?? DateTime.now(), widget.period.label);

  Future<void> _pickDate() async {
    final first = widget.period.startDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: _effectiveDate,
      firstDate: first,
      lastDate: DateTime(first.year, first.month + 1, 0),
    );
    if (picked != null) setState(() => _date = picked);
  }

  /// Qty x1000 dalam satuan barang dari isian.
  int? _readQty(String text, ItemUnit unit) =>
      unit == ItemUnit.kg && _inGrams ? parseGrams(text) : parseQty(text);

  /// Menjalankan [action]; mengembalikan `false` bila ditolak aturan.
  Future<bool> _run(Future<void> Function(AppDatabase db) action) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    String? error;
    try {
      await action(ref.read(databaseProvider));
    } on EntryException catch (e) {
      error = e.message;
    } on PeriodException catch (e) {
      error = e.message;
    } on NegativeBalanceException catch (e) {
      error =
          'Ditolak: stok tidak cukup. Saldo akan menjadi '
          '${formatQty(e.balance)} pada ${formatDate(e.date)}.';
    }
    if (mounted) {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
    return error == null;
  }

  Future<void> _save(ItemUnit unit) async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final existing = widget.existing;
    final type = _effectiveType;
    final qty = _readQty(_qty.text, unit)!;
    late int itemId;

    final saved = await _run(
      // Satu transaksi supaya barang baru tidak tertinggal bila mutasi ditolak.
      (db) => db.transaction(() async {
        itemId =
            _itemId ??
            (await db.itemsDao.createItem(
              name: _name.text,
              variety: _variety,
              category: _category,
              unit: _unit,
            )).id;
        if (existing == null) {
          await db.entriesDao.createEntry(
            itemId: itemId,
            type: type,
            qty: qty,
            date: _effectiveDate,
            note: _note.text,
          );
        } else {
          await db.entriesDao.updateEntry(
            existing.entry.id,
            itemId: itemId,
            type: type,
            qty: qty,
            date: _effectiveDate,
            note: _note.text,
          );
        }
      }),
    );
    if (!saved || !mounted) return;

    messenger.showSnackBar(const SnackBar(content: Text('Mutasi tersimpan.')));
    if (existing != null) {
      navigator.pop();
      return;
    }
    // Barang, jenis, dan tanggal dipertahankan untuk input berikutnya.
    setState(() {
      _itemId = itemId;
      _name.clear();
      _qty.clear();
      _note.clear();
    });
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus mutasi?'),
        content: const Text('Saldo barang akan dihitung ulang.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final deleted = await _run(
      (db) => db.entriesDao.deleteEntry(widget.existing!.entry.id),
    );
    if (deleted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = ref.watch(itemsProvider).value ?? const <Item>[];
    final balances =
        ref.watch(balancesProvider(widget.period.id)).value ?? const {};
    final item = items.where((i) => i.id == _itemId).firstOrNull;
    final unit = item?.unit ?? _unit;
    final type = _effectiveType;
    const gap = SizedBox(height: 16);

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        // Ruang bawah agar tombol tidak tertutup SnackBar.
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Periode ${formatPeriodLabel(widget.period.label)}',
              style: theme.textTheme.labelLarge,
            ),
            gap,
            DropdownButtonFormField<int?>(
              // Dibuat ulang saat pilihan atau daftar berubah dari luar.
              key: ValueKey((_itemId, items.length)),
              initialValue: item?.id,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Barang'),
              items: [
                const DropdownMenuItem(child: Text('Barang baru')),
                for (final i in items)
                  DropdownMenuItem(
                    value: i.id,
                    child: Text(
                      '${i.code} · ${i.name}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _itemId = value),
            ),
            if (item != null) ...[
              const SizedBox(height: 8),
              Text(
                '${item.category.label} · ${item.variety.label}\n'
                'Saldo saat ini: ${formatQty(balances[item.id] ?? 0)} '
                '${item.unit.name}',
                style: theme.textTheme.bodySmall,
              ),
            ] else if (_itemId == null)
              ..._newItemFields(),
            gap,
            DropdownButtonFormField<EntryType>(
              key: ValueKey(type),
              initialValue: type,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Jenis mutasi'),
              items: [
                for (final t in _types)
                  DropdownMenuItem(value: t, child: Text(t.label)),
              ],
              onChanged: (value) => setState(() => _type = value!),
            ),
            gap,
            _qtyField(unit),
            gap,
            InkWell(
              onTap: type == EntryType.opening ? null : _pickDate,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Tanggal',
                  suffixIcon: const Icon(Icons.calendar_today_outlined),
                  helperText: type == EntryType.opening
                      ? 'Opening Stock selalu di awal periode'
                      : null,
                ),
                child: Text(formatDate(_effectiveDate)),
              ),
            ),
            gap,
            TextFormField(
              controller: _note,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
              ),
              textCapitalization: TextCapitalization.sentences,
              minLines: 1,
              maxLines: 3,
            ),
            if (_error != null) ...[
              gap,
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            gap,
            FilledButton(
              onPressed: _saving ? null : () => _save(unit),
              child: const Text('Simpan'),
            ),
            if (widget.existing != null)
              TextButton(
                onPressed: _saving ? null : _delete,
                child: const Text('Hapus mutasi'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _qtyField(ItemUnit unit) {
    final grams = unit == ItemUnit.kg && _inGrams;
    // Tampilkan hasil konversi agar salah satuan langsung terlihat.
    final converted = grams ? parseGrams(_qty.text) : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Expanded(
          child: TextFormField(
            controller: _qty,
            decoration: InputDecoration(
              labelText: 'Jumlah',
              // Barang kg memakai tombol g / kg di sebelahnya.
              suffixText: unit == ItemUnit.kg ? null : unit.name,
              helperText: converted == null
                  ? null
                  : '= ${formatQty(converted)} kg',
              errorMaxLines: 3,
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            // Error lama hilang begitu isian dibetulkan.
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            onChanged: (_) => setState(() {}),
            validator: (text) {
              final qty = _readQty(text ?? '', unit);
              if (qty == null) {
                return grams
                    ? 'Isi gram dalam bilangan bulat (contoh 250)'
                    : 'Isi angka, desimal pakai koma (contoh 12,5)';
              }
              try {
                ensureValidQty(qty, unit);
              } on EntryException catch (e) {
                return e.message;
              }
              return null;
            },
          ),
        ),
        if (unit == ItemUnit.kg)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: true, label: Text('g')),
                ButtonSegment(value: false, label: Text('kg')),
              ],
              selected: {_inGrams},
              onSelectionChanged: (value) =>
                  setState(() => _inGrams = value.single),
            ),
          ),
      ],
    );
  }

  List<Widget> _newItemFields() {
    const gap = SizedBox(height: 16);
    return [
      gap,
      TextFormField(
        controller: _name,
        decoration: const InputDecoration(labelText: 'Nama bean'),
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        validator: (value) =>
            (value ?? '').trim().isEmpty ? 'Nama wajib diisi' : null,
      ),
      gap,
      SegmentedButton<ItemCategory>(
        segments: [
          for (final c in ItemCategory.values)
            ButtonSegment(value: c, label: Text(c.label)),
        ],
        selected: {_category},
        onSelectionChanged: (value) => setState(() => _category = value.single),
      ),
      const SizedBox(height: 8),
      _NextCode(category: _category),
      gap,
      DropdownButtonFormField<ItemVariety>(
        initialValue: _variety,
        decoration: const InputDecoration(labelText: 'Varietas'),
        items: [
          for (final v in ItemVariety.values)
            DropdownMenuItem(value: v, child: Text(v.label)),
        ],
        onChanged: (value) => _variety = value!,
      ),
      gap,
      DropdownButtonFormField<ItemUnit>(
        initialValue: _unit,
        decoration: const InputDecoration(labelText: 'Satuan'),
        items: [
          for (final u in ItemUnit.values)
            DropdownMenuItem(value: u, child: Text(u.name)),
        ],
        onChanged: (value) => setState(() => _unit = value!),
      ),
    ];
  }
}

/// Pratinjau kode; kode final dibuat saat disimpan.
class _NextCode extends ConsumerWidget {
  const _NextCode({required this.category});

  final ItemCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(itemsProvider).value ?? const <Item>[];
    final code = nextItemCode(category, items.map((i) => i.code));
    return Text(
      'Kode otomatis: $code',
      style: Theme.of(context).textTheme.bodySmall,
    );
  }
}
