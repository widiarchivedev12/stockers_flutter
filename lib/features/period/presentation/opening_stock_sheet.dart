import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/formatters/qty_format.dart';
import '../../entries/domain/stock_balance.dart';
import '../../items/domain/item.dart';
import '../data/opening_stock_dao.dart';
import '../domain/period_rules.dart';

/// Isi saldo awal barang baru atau yang sudah ada; [current] untuk mengubah.
Future<void> showOpeningStockSheet(
  BuildContext context, {
  required int periodId,
  required List<Item> availableItems,
  OpeningStock? current,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => _OpeningStockForm(
      periodId: periodId,
      availableItems: availableItems,
      current: current,
    ),
  );
}

class _OpeningStockForm extends ConsumerStatefulWidget {
  const _OpeningStockForm({
    required this.periodId,
    required this.availableItems,
    this.current,
  });

  final int periodId;
  final List<Item> availableItems;
  final OpeningStock? current;

  @override
  ConsumerState<_OpeningStockForm> createState() => _OpeningStockFormState();
}

class _OpeningStockFormState extends ConsumerState<_OpeningStockForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  late final _qty = TextEditingController(
    text: widget.current == null ? '' : formatQty(widget.current!.entry.qtyIn),
  );

  /// `null` berarti membuat barang baru.
  Item? _item;
  var _category = ItemCategory.greenBean;
  var _variety = ItemVariety.arabica;
  var _unit = ItemUnit.kg;
  var _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _item = widget.current?.item;
  }

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    super.dispose();
  }

  String? _validateQty(String? text) {
    final qty = parseQty(text ?? '');
    if (qty == null) return 'Isi angka, desimal pakai koma (contoh 12,5)';
    if (qty == 0) return 'Jumlah harus lebih dari 0';
    if ((_item?.unit ?? _unit) == ItemUnit.pcs && qty % 1000 != 0) {
      return 'Satuan pcs harus bilangan bulat';
    }
    return null;
  }

  Future<void> _run(Future<void> Function(AppDatabase db) action) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    try {
      await action(ref.read(databaseProvider));
      navigator.pop();
    } on PeriodException catch (e) {
      _fail(e.message);
    } on NegativeBalanceException {
      _fail('Ditolak: saldo barang ini akan menjadi negatif.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = message;
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final qty = parseQty(_qty.text)!;
    _run(
      // Satu transaksi supaya barang baru tidak tertinggal tanpa saldo.
      (db) => db.transaction(() async {
        final item =
            _item ??
            await db.itemsDao.createItem(
              name: _name.text,
              variety: _variety,
              category: _category,
              unit: _unit,
            );
        await db.openingStockDao.setOpening(
          periodId: widget.periodId,
          itemId: item.id,
          qty: qty,
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.current;
    final theme = Theme.of(context);
    const gap = SizedBox(height: 16);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Opening Stock', style: theme.textTheme.titleLarge),
            gap,
            if (current != null)
              Text('${current.item.code} · ${current.item.name}')
            else ...[
              DropdownButtonFormField<Item?>(
                initialValue: _item,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Barang'),
                items: [
                  const DropdownMenuItem(child: Text('Barang baru')),
                  for (final item in widget.availableItems)
                    DropdownMenuItem(
                      value: item,
                      child: Text('${item.code} · ${item.name}'),
                    ),
                ],
                onChanged: (value) => setState(() => _item = value),
              ),
              if (_item == null) ...[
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
                  onSelectionChanged: (value) =>
                      setState(() => _category = value.single),
                ),
                gap,
                DropdownButtonFormField<ItemVariety>(
                  initialValue: _variety,
                  decoration: const InputDecoration(labelText: 'Jenis'),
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
              ],
            ],
            gap,
            TextFormField(
              controller: _qty,
              decoration: InputDecoration(
                labelText: 'Jumlah awal',
                suffixText: (_item?.unit ?? _unit).name,
                errorMaxLines: 2,
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: _validateQty,
            ),
            if (_error != null) ...[
              gap,
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            gap,
            FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Simpan'),
            ),
            if (current != null)
              TextButton(
                onPressed: _saving
                    ? null
                    : () => _run(
                        (db) => db.openingStockDao.removeOpening(current.entry),
                      ),
                child: const Text('Hapus'),
              ),
          ],
        ),
      ),
    );
  }
}
