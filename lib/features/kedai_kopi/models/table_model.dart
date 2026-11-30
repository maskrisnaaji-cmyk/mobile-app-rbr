class KedaiTable {
  final int id;
  final String tableNumber;
  final int capacity;
  final String status;

  const KedaiTable(
      {required this.id,
      required this.tableNumber,
      required this.capacity,
      required this.status});

  factory KedaiTable.fromJson(Map<String, dynamic> json) {
    return KedaiTable(
      id: int.tryParse('${json['id']}') ?? 0,
      tableNumber: '${json['table_number'] ?? ''}',
      capacity: int.tryParse('${json['capacity']}') ?? 2,
      status: '${json['status'] ?? 'AVAILABLE'}'.toUpperCase(),
    );
  }

  int get number =>
      int.tryParse(RegExp(r'\d+').firstMatch(tableNumber)?.group(0) ?? '') ?? 0;
  bool get isAvailable => status == 'AVAILABLE';
}
