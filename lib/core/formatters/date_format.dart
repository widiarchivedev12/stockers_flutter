import 'package:intl/intl.dart';

/// `2026-11` menjadi `November 2026`.
String formatPeriodLabel(String label) =>
    DateFormat('MMMM yyyy', 'id_ID').format(DateTime.parse('$label-01'));

String formatDate(DateTime date) =>
    DateFormat('d MMM yyyy', 'id_ID').format(date);
