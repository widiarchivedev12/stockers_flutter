import 'package:flutter/material.dart';

import '../../../shared/widgets/placeholder_screen.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Laporan',
      message: 'Laporan periode belum tersedia.',
    );
  }
}
