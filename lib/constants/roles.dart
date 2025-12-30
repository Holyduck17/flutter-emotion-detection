enum UserRole { patient, psychiatry }

extension UserRoleLabel on UserRole {
  String get label => switch (this) {
        UserRole.patient => 'Patient',
        UserRole.psychiatry => 'Psychiatry',
      };
}
