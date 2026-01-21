import 'category.dart';

enum TripStatus { ongoing, completed }

class Trip {
  final String id;
  final String name;
  final String location;
  final double totalBudget;
  final String inviteCode;
  final List<String> memberIds;
  final bool isRosterLocked;
  final TripStatus status;
  final List<CategoryBudget> categoryBudgets;
  final double totalSpent;

  Trip({
    required this.id,
    required this.name,
    this.location = '',
    required this.totalBudget,
    required this.inviteCode,
    required this.memberIds,
    this.isRosterLocked = false,
    this.status = TripStatus.ongoing,
    this.categoryBudgets = const [],
    this.totalSpent = 0,
  });

  double get budgetPercentUsed =>
      totalBudget > 0 ? (totalSpent / totalBudget) * 100 : 0;

  double get remainingBudget => totalBudget - totalSpent;

  double get unallocatedBudget {
    final allocated = categoryBudgets.fold<double>(
      0,
      (sum, cat) => sum + cat.limit,
    );
    return totalBudget - allocated;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'location': location,
      'totalBudget': totalBudget,
      'inviteCode': inviteCode,
      'memberIds': memberIds,
      'isRosterLocked': isRosterLocked,
      'status': status.name,
      'categoryBudgets': categoryBudgets.map((c) => c.toMap()).toList(),
      'totalSpent': totalSpent,
    };
  }

  factory Trip.fromMap(Map<String, dynamic> map) {
    return Trip(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      location: map['location'] ?? '',
      totalBudget: (map['totalBudget'] ?? 0).toDouble(),
      inviteCode: map['inviteCode'] ?? '',
      memberIds: List<String>.from(map['memberIds'] ?? []),
      isRosterLocked: map['isRosterLocked'] ?? false,
      status: TripStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => TripStatus.ongoing,
      ),
      categoryBudgets: (map['categoryBudgets'] as List<dynamic>?)
              ?.map((c) => CategoryBudget.fromMap(c))
              .toList() ??
          [],
      totalSpent: (map['totalSpent'] ?? 0).toDouble(),
    );
  }

  Trip copyWith({
    String? id,
    String? name,
    String? location,
    double? totalBudget,
    String? inviteCode,
    List<String>? memberIds,
    bool? isRosterLocked,
    TripStatus? status,
    List<CategoryBudget>? categoryBudgets,
    double? totalSpent,
  }) {
    return Trip(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      totalBudget: totalBudget ?? this.totalBudget,
      inviteCode: inviteCode ?? this.inviteCode,
      memberIds: memberIds ?? this.memberIds,
      isRosterLocked: isRosterLocked ?? this.isRosterLocked,
      status: status ?? this.status,
      categoryBudgets: categoryBudgets ?? this.categoryBudgets,
      totalSpent: totalSpent ?? this.totalSpent,
    );
  }
}
