/// File backup yang ditolak; [message] siap ditampilkan ke pengguna.
class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// `stockers-backup-YYYYMMDD-HHmm.db`.
String backupFileName(DateTime now) {
  String two(int value) => value.toString().padLeft(2, '0');
  return 'stockers-backup-'
      '${now.year}${two(now.month)}${two(now.day)}-'
      '${two(now.hour)}${two(now.minute)}.db';
}

/// Data hanya ada di HP, jadi diingatkan tiap minggu.
bool isBackupDue(DateTime? lastBackup, DateTime now) =>
    lastBackup == null || now.difference(lastBackup).inDays >= 7;
