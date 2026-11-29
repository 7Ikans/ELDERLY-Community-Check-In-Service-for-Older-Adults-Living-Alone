enum UserRole {
  adminRt,
  volunteer,
  family,
}

extension UserRoleMeta on UserRole {
  String get apiValue {
    switch (this) {
      case UserRole.adminRt:
        return 'ADMIN_RT';
      case UserRole.volunteer:
        return 'VOLUNTEER';
      case UserRole.family:
        return 'FAMILY';
    }
  }

  String get demoUserId {
    switch (this) {
      case UserRole.adminRt:
        return 'demo-admin-rt';
      case UserRole.volunteer:
        return 'demo-volunteer';
      case UserRole.family:
        return 'demo-family';
    }
  }

  String get label {
    switch (this) {
      case UserRole.adminRt:
        return 'Ketua RT';
      case UserRole.volunteer:
        return 'Relawan';
      case UserRole.family:
        return 'Keluarga';
    }
  }

  String get defaultDisplayName {
    switch (this) {
      case UserRole.adminRt:
        return 'Pak Budi Santoso';
      case UserRole.volunteer:
        return 'Mbak Siti Aminah';
      case UserRole.family:
        return 'Mas Andi Wijaya';
    }
  }

  String? get defaultMicroCluster {
    switch (this) {
      case UserRole.volunteer:
        return 'Klaster A';
      case UserRole.adminRt:
      case UserRole.family:
        return null;
    }
  }

  String get roleDescription {
    switch (this) {
      case UserRole.adminRt:
        return 'Pantau seluruh warga lansia di RT, kelola jadwal piket, pairing gelang, dan eskalasi.';
      case UserRole.volunteer:
        return 'Pantau mikro-klaster (2–3 rumah), kirim check-in kamera langsung, dan klaim alarm darurat.';
      case UserRole.family:
        return 'Pantau kondisi lansia keluarga secara real-time, foto kunjungan tertutup, dan Live Dispatch.';
    }
  }

  String get homeTabLabel {
    switch (this) {
      case UserRole.adminRt:
        return 'Beranda RT';
      case UserRole.volunteer:
        return 'Beranda Relawan';
      case UserRole.family:
        return 'Beranda Keluarga';
    }
  }

  bool get hasRosterTab {
    switch (this) {
      case UserRole.adminRt:
      case UserRole.volunteer:
        return true;
      case UserRole.family:
        return false;
    }
  }
}

class DemoSession {
  const DemoSession({
    required this.role,
    required this.userId,
    required this.displayName,
    this.microCluster,
  });

  factory DemoSession.fromRole(UserRole role) {
    return DemoSession(
      role: role,
      userId: role.demoUserId,
      displayName: role.defaultDisplayName,
      microCluster: role.defaultMicroCluster,
    );
  }

  final UserRole role;
  final String userId;
  final String displayName;
  final String? microCluster;

  Map<String, String> toHeaders() {
    return {
      'x-demo-user-id': userId,
      'x-demo-role': role.apiValue,
    };
  }
}
