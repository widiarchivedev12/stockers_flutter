import 'package:flutter/material.dart';

import '../../../core/formatters/date_format.dart';
import '../../../core/formatters/qty_format.dart';
import '../data/periods_dao.dart';

/// Mengembalikan label terpilih, atau `null` bila dibatalkan.
Future<String?> showOpenPeriodDialog(
  BuildContext context,
  List<String> labels,
) {
  var selected = labels.first;
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Buka Periode'),
      content: DropdownButtonFormField<String>(
        initialValue: selected,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Bulan'),
        items: [
          for (final label in labels)
            DropdownMenuItem(
              value: label,
              child: Text(formatPeriodLabel(label)),
            ),
        ],
        onChanged: (value) => selected = value!,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, selected),
          child: const Text('Buka'),
        ),
      ],
    ),
  );
}

/// Pratinjau saldo akhir sebelum tutup buku; `true` bila disetujui.
Future<bool> showClosePeriodDialog(
  BuildContext context, {
  required String label,
  required List<ItemSummary> summaries,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Tutup buku ${formatPeriodLabel(label)}?'),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Setelah ditutup, mutasi periode ini tidak bisa diubah lagi.',
          ),
          const SizedBox(height: 16),
          if (summaries.isEmpty)
            const Text('Belum ada mutasi pada periode ini.'),
          for (final s in summaries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              // Saldo turun ke baris berikut bila tidak muat.
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                children: [
                  Text('${s.item.code} · ${s.item.name}'),
                  Text('${formatQty(s.closing)} ${s.item.unit.name}'),
                ],
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Tutup Buku'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
