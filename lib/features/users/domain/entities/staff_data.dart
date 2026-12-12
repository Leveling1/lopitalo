import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/enums/enums.dart';

/// Membre du personnel.
class StaffMember extends Equatable {
  const StaffMember({
    required this.initials,
    required this.name,
    required this.role,
    required this.service,
    required this.status,
    required this.tone,
    required this.line,
  });

  final String initials;
  final String name;
  final String role;
  final String service;
  final String status;
  final StatusTone tone;

  /// Rôle et services, sous le nom (« Infirmière · Chirurgie »).
  final String line;

  @override
  List<Object?> get props => [name, role, service, status];
}

/// Tout ce qu'affichent les écrans du personnel.
class StaffData extends Equatable {
  const StaffData({
    required this.establishment,
    required this.accountCount,
    required this.filters,
    required this.tabletFilters,
    required this.desktopFilters,
    required this.staff,
    required this.selected,
    required this.selectedStatus,
    required this.selectedFacts,
    required this.activityTitle,
    required this.activity,
    required this.pending,
    required this.pendingTitle,
    required this.pendingDetail,
    required this.pendingFacts,
    required this.newLastName,
    required this.newFirstName,
    required this.newPhone,
    required this.roles,
    required this.role,
    required this.services,
    required this.service,
    required this.code,
    required this.codeHelp,
    required this.codeValidity,
    required this.codeValidityDetail,
    required this.rolesTable,
  });

  final String establishment;
  final int accountCount;
  final List<String> filters;
  final List<String> tabletFilters;
  final List<String> desktopFilters;
  final List<StaffMember> staff;

  /// Membre affiché à droite (tablette, ordinateur).
  final StaffMember selected;
  final String selectedStatus;
  final List<(String, String)> selectedFacts;
  final String activityTitle;
  final String activity;

  /// Membre dont le compte est à activer.
  final StaffMember pending;
  final String pendingTitle;
  final String pendingDetail;
  final List<(String, String, bool)> pendingFacts;
  final String newLastName;
  final String newFirstName;
  final String newPhone;

  /// Rôles et services définis par l'établissement.
  final List<String> roles;
  final int role;
  final List<String> services;
  final int service;

  /// Code d'activation (« K7M », « 4QX »).
  final (String, String) code;
  final String codeHelp;
  final String codeValidity;
  final String codeValidityDetail;

  /// Rôle, comptes, à activer.
  final List<(String, int, int)> rolesTable;

  @override
  List<Object?> get props => [establishment, staff, selected];
}
