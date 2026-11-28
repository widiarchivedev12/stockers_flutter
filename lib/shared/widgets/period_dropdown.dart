import 'package:flutter/material.dart';

import '../../core/database/app_database.dart';
import '../../core/formatters/date_format.dart';

class PeriodDropdown extends StatelessWidget {
  const PeriodDropdown({
    super.key,
    required this.periods,
    required this.value,
    required this.onChanged,
  });

  final List<Period> periods;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      key: ValueKey((value, periods.length)),
      initialValue: value,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Periode'),
      items: [
        for (final period in periods)
          DropdownMenuItem(
            value: period.id,
            child: Text(formatPeriodLabel(period.label)),
          ),
      ],
      onChanged: (value) => onChanged(value!),
    );
  }
}
