enum PeriodStatus { open, closed }

/// Label periode `YYYY-MM` dari sebuah tanggal.
String periodLabelOf(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}';
