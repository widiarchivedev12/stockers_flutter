import 'package:flutter/material.dart';

import '../../../shared/widgets/placeholder_screen.dart';

class EntryListScreen extends StatelessWidget {
  const EntryListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Mutasi',
      message: 'Daftar mutasi belum tersedia.',
    );
  }
}
