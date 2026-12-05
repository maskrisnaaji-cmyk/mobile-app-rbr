class KedaiTable {
  final int id;
  final String tableNumber;
  final int capacity;
  final String status;
  final String? occupiedByEmail;
  final String? occupiedByName;
  final String? occupiedSince;

  const KedaiTable({
    required this.id,
    required this.tableNumber,
    required this.capacity,
    required this.status,
    this.occupiedByEmail,
    this.occupiedByName,
    this.occupiedSince,
  });

  factory KedaiTable.fromJson(Map<String, dynamic> json) {
    final rawStatus = '${json['status'] ?? 'kosong'}'.trim().toLowerCase();
    final normalizedStatus =
        (rawStatus == 'available' || rawStatus == 'kosong')
            ? 'kosong'
            : 'terisi';
    return KedaiTable(
      id: int.tryParse('${json['id']}') ?? 0,
      tableNumber: '${json['table_number'] ?? ''}',
      capacity: int.tryParse('${json['capacity']}') ?? 2,
      status: normalizedStatus,
      occupiedByEmail: json['occupied_by_email']?.toString(),
      occupiedByName: json['occupied_by_name']?.toString(),
      occupiedSince: json['occupied_since']?.toString(),
    );
  }

  int get number =>
      int.tryParse(RegExp(r'\d+').firstMatch(tableNumber)?.group(0) ?? '') ?? 0;
  bool get isAvailable => status == 'kosong';

  bool isOccupiedBy(String? email) {
    if (isAvailable || email == null || email.trim().isEmpty) return false;
    return (occupiedByEmail ?? '').trim().toLowerCase() ==
        email.trim().toLowerCase();
  }
}

class KedaiTablesResult {
  final List<KedaiTable> tables;
  final int availableCount;
  final int totalCount;
  final KedaiTable? activeTable;

  const KedaiTablesResult({
    required this.tables,
    required this.availableCount,
    required this.totalCount,
    this.activeTable,
  });
}
