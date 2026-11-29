class VolunteerSummary {
  const VolunteerSummary({
    required this.id,
    required this.name,
    required this.isAvailable,
    this.phone,
    this.microCluster,
  });

  factory VolunteerSummary.fromJson(Map<String, dynamic> json) {
    final available = json['isAvailable'] as bool?;
    final unavailable = json['isUnavailable'] as bool?;
    return VolunteerSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String?,
      microCluster: json['microCluster'] as String?,
      isAvailable: available ?? !(unavailable ?? false),
    );
  }

  final String id;
  final String name;
  final String? phone;
  final String? microCluster;
  final bool isAvailable;
}

class RosterElderItem {
  const RosterElderItem({
    required this.id,
    required this.name,
    required this.age,
    required this.address,
    required this.houseNumber,
    required this.microCluster,
    required this.currentStatusColor,
    required this.monitoringMode,
    required this.isPausedAway,
    this.microClusterId,
    this.notes,
  });

  factory RosterElderItem.fromJson(Map<String, dynamic> json) {
    return RosterElderItem(
      id: json['id'] as String,
      name: json['name'] as String,
      age: (json['age'] as num).toInt(),
      address: json['address'] as String,
      houseNumber: json['houseNumber'] as String? ?? '-',
      microCluster: json['microCluster'] as String? ?? '-',
      microClusterId: json['microClusterId'] as String?,
      currentStatusColor: json['currentStatusColor'] as String? ?? 'HIJAU',
      monitoringMode: json['monitoringMode'] as String? ?? 'SMARTBAND',
      isPausedAway: json['isPausedAway'] as bool? ?? false,
      notes: json['notes'] as String?,
    );
  }

  final String id;
  final String name;
  final int age;
  final String address;
  final String houseNumber;
  final String microCluster;
  final String? microClusterId;
  final String currentStatusColor;
  final String monitoringMode;
  final bool isPausedAway;
  final String? notes;
}

class MicroClusterInfo {
  const MicroClusterInfo({
    required this.id,
    required this.name,
    required this.elders,
    this.areaNote,
  });

  factory MicroClusterInfo.fromJson(Map<String, dynamic> json) {
    final rawElders = json['elders'] as List<dynamic>? ?? const [];
    return MicroClusterInfo(
      id: json['id'] as String,
      name: json['name'] as String,
      areaNote: json['areaNote'] as String?,
      elders: rawElders
          .map((e) => RosterElderItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final String id;
  final String name;
  final String? areaNote;
  final List<RosterElderItem> elders;
}

class DutyRosterItem {
  const DutyRosterItem({
    required this.id,
    required this.microCluster,
    required this.scheduleLabel,
    required this.visitWindowStart,
    required this.visitWindowEnd,
    required this.visitDays,
    required this.primaryVolunteer,
    required this.backupVolunteer,
    required this.activeVolunteer,
    required this.isRedirected,
    this.redirectReason,
    this.redirectedAt,
  });

  factory DutyRosterItem.fromJson(Map<String, dynamic> json) {
    return DutyRosterItem(
      id: json['id'] as String,
      microCluster: MicroClusterInfo.fromJson(
        json['microCluster'] as Map<String, dynamic>,
      ),
      scheduleLabel: json['scheduleLabel'] as String,
      visitWindowStart: json['visitWindowStart'] as String,
      visitWindowEnd: json['visitWindowEnd'] as String,
      visitDays: json['visitDays'] as String? ?? 'Setiap Hari',
      primaryVolunteer: VolunteerSummary.fromJson(
        json['primaryVolunteer'] as Map<String, dynamic>,
      ),
      backupVolunteer: VolunteerSummary.fromJson(
        json['backupVolunteer'] as Map<String, dynamic>,
      ),
      activeVolunteer: VolunteerSummary.fromJson(
        json['activeVolunteer'] as Map<String, dynamic>,
      ),
      isRedirected: json['isRedirected'] as bool? ?? false,
      redirectReason: json['redirectReason'] as String?,
      redirectedAt: json['redirectedAt'] != null
          ? DateTime.tryParse(json['redirectedAt'] as String)
          : null,
    );
  }

  final String id;
  final MicroClusterInfo microCluster;
  final String scheduleLabel;
  final String visitWindowStart;
  final String visitWindowEnd;
  final String visitDays;
  final VolunteerSummary primaryVolunteer;
  final VolunteerSummary backupVolunteer;
  final VolunteerSummary activeVolunteer;
  final bool isRedirected;
  final String? redirectReason;
  final DateTime? redirectedAt;
}

class RosterDashboardData {
  const RosterDashboardData({
    required this.role,
    required this.dataMinimizationActive,
    required this.rosters,
    this.currentUser,
    this.volunteers = const [],
    this.elders = const [],
  });

  factory RosterDashboardData.fromJson(Map<String, dynamic> json) {
    final rawRosters = json['rosters'] as List<dynamic>? ?? const [];
    final rawVolunteers = json['volunteers'] as List<dynamic>? ?? const [];
    final rawElders = json['elders'] as List<dynamic>? ?? const [];

    return RosterDashboardData(
      role: json['role'] as String? ?? '',
      dataMinimizationActive: json['dataMinimizationActive'] as bool? ?? false,
      currentUser: json['currentUser'] != null
          ? VolunteerSummary.fromJson(
              json['currentUser'] as Map<String, dynamic>,
            )
          : null,
      rosters: rawRosters
          .map((e) => DutyRosterItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      volunteers: rawVolunteers
          .map((e) => VolunteerSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      elders: rawElders
          .map((e) => RosterElderItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final String role;
  final bool dataMinimizationActive;
  final VolunteerSummary? currentUser;
  final List<DutyRosterItem> rosters;
  final List<VolunteerSummary> volunteers;
  final List<RosterElderItem> elders;
}

class AvailabilityUpdateResult {
  const AvailabilityUpdateResult({
    required this.message,
    required this.isAvailable,
    required this.redirectedCount,
    required this.affectedRosters,
  });

  factory AvailabilityUpdateResult.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] as Map<String, dynamic>;
    final rawRosters = json['affectedRosters'] as List<dynamic>? ?? const [];
    return AvailabilityUpdateResult(
      message: json['message'] as String? ?? 'Status ketersediaan diperbarui.',
      isAvailable: userMap['isAvailable'] as bool? ?? true,
      redirectedCount: (json['redirectedCount'] as num?)?.toInt() ?? 0,
      affectedRosters: rawRosters
          .map((e) => DutyRosterItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final String message;
  final bool isAvailable;
  final int redirectedCount;
  final List<DutyRosterItem> affectedRosters;
}
