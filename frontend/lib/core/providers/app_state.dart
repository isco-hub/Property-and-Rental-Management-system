import 'dart:async' show unawaited;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import '../di/providers.dart';

// ── Models ────────────────────────────────────────────────────────────────────

enum UnitStatus { occupied, vacant, maintenance }

class AppUnit {
  final String id, name, propertyId;
  final int rentAmount;
  final UnitStatus status;
  final String? tenantId, tenantName, tenantPhone, leaseStart, leaseEnd;

  AppUnit({
    required this.id,
    required this.name,
    required this.propertyId,
    required this.rentAmount,
    this.status = UnitStatus.vacant,
    this.tenantId,
    this.tenantName,
    this.tenantPhone,
    this.leaseStart,
    this.leaseEnd,
  });

  factory AppUnit.fromJson(Map<String, dynamic> j) => AppUnit(
        id: j['id'].toString(),
        name: j['unit_number'] ?? '',
        propertyId: j['property'].toString(),
        rentAmount: (double.tryParse(j['rent_amount'].toString()) ?? 0).toInt(),
        status: j['is_occupied'] == true ? UnitStatus.occupied : UnitStatus.vacant,
      );
}

class AppProperty {
  final String id, name, location, type;
  final int totalUnits;
  AppProperty({required this.id, required this.name, required this.location, required this.type, this.totalUnits = 0});

  factory AppProperty.fromJson(Map<String, dynamic> j) => AppProperty(
        id: j['id'].toString(),
        name: j['name'] ?? '',
        location: j['address'] ?? '',
        type: j['property_type'] ?? 'apartment',
        totalUnits: j['total_units'] ?? 0,
      );
}

class AppTenant {
  final String id, name, phone, unitId, propertyId, unitName, propertyName;
  final int rentAmount;
  final String leaseStart, leaseEnd;
  final String? email, nationalId;

  AppTenant({
    required this.id,
    required this.name,
    required this.phone,
    required this.unitId,
    required this.propertyId,
    required this.unitName,
    required this.propertyName,
    required this.rentAmount,
    required this.leaseStart,
    required this.leaseEnd,
    this.email,
    this.nationalId,
  });

  factory AppTenant.fromLease(Map<String, dynamic> lease) => AppTenant(
        id: lease['tenant'].toString(),
        name: lease['tenant_name'] ?? '',
        phone: lease['tenant_phone'] ?? '',
        unitId: lease['unit'].toString(),
        propertyId: '',
        unitName: lease['unit_number'] ?? '',
        propertyName: lease['property_name'] ?? '',
        rentAmount: (double.tryParse(lease['rent_amount']?.toString() ?? '0') ?? 0).toInt(),
        leaseStart: lease['start_date'] ?? '',
        leaseEnd: lease['end_date'] ?? '',
      );
}

class AppPayment {
  final String id, leaseId, tenantId, tenantName, unitName, method;
  final int amount;
  final DateTime date;
  final String status;

  AppPayment({
    required this.id,
    this.leaseId = '',
    this.tenantId = '',
    required this.tenantName,
    required this.unitName,
    required this.method,
    required this.amount,
    required this.date,
    this.status = 'Completed',
  });

  factory AppPayment.fromJson(Map<String, dynamic> j) {
    final lease = j['lease_detail'] as Map<String, dynamic>?;
    return AppPayment(
      id: j['id'].toString(),
      leaseId: j['lease'].toString(),
      tenantId: lease?['tenant']?.toString() ?? '',
      tenantName: lease?['tenant_name'] ?? '',
      unitName: lease?['unit_number'] ?? '',
      method: j['method'] ?? 'cash',
      amount: (double.tryParse(j['amount'].toString()) ?? 0).toInt(),
      date: DateTime.tryParse(j['paid_at'] ?? '') ?? DateTime.now(),
      status: 'Completed',
    );
  }
}

class AppNotification {
  final int id;
  final String title, message, type;
  final bool isRead;
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'] as int,
        title: j['title'] ?? '',
        message: j['message'] ?? '',
        type: j['type'] ?? 'system',
        isRead: j['is_read'] ?? false,
        createdAt: DateTime.tryParse(j['created_at'] ?? '') ?? DateTime.now(),
      );
}

class AppInvoice {
  final int id;
  final String tenantName, unitName, period, dueDate, status;
  final int amount;

  AppInvoice({
    required this.id,
    required this.tenantName,
    required this.unitName,
    required this.period,
    required this.dueDate,
    required this.status,
    required this.amount,
  });

  factory AppInvoice.fromJson(Map<String, dynamic> j) => AppInvoice(
        id: j['id'] as int,
        tenantName: j['tenant_name'] ?? '',
        unitName: j['unit_name'] ?? '',
        period: j['period'] ?? '',
        dueDate: j['due_date'] ?? '',
        status: j['status'] ?? 'pending',
        amount: (double.tryParse(j['amount'].toString()) ?? 0).toInt(),
      );

  AppInvoice copyWith({String? status}) => AppInvoice(
        id: id,
        tenantName: tenantName,
        unitName: unitName,
        period: period,
        dueDate: dueDate,
        status: status ?? this.status,
        amount: amount,
      );
}

class MaintenanceRequest {
  final int id;
  final String title, description, priority, status, unitName, propertyName, reportedByName;
  final DateTime createdAt;

  MaintenanceRequest({
    required this.id,
    required this.title,
    required this.description,
    required this.priority,
    required this.status,
    required this.unitName,
    required this.propertyName,
    required this.reportedByName,
    required this.createdAt,
  });

  factory MaintenanceRequest.fromJson(Map<String, dynamic> j) => MaintenanceRequest(
        id: j['id'] as int,
        title: j['title'] ?? '',
        description: j['description'] ?? '',
        priority: j['priority'] ?? 'medium',
        status: j['status'] ?? 'open',
        unitName: j['unit_name'] ?? '',
        propertyName: j['property_name'] ?? '',
        reportedByName: j['reported_by_name'] ?? '',
        createdAt: DateTime.tryParse(j['created_at'] ?? '') ?? DateTime.now(),
      );

  MaintenanceRequest copyWith({String? title, String? description, String? priority, String? status}) =>
      MaintenanceRequest(
        id: id, title: title ?? this.title, description: description ?? this.description,
        priority: priority ?? this.priority, status: status ?? this.status,
        unitName: unitName, propertyName: propertyName,
        reportedByName: reportedByName, createdAt: createdAt,
      );
}

// ── State ─────────────────────────────────────────────────────────────────────

class AppState {
  final List<AppProperty> properties;
  final List<AppUnit> units;
  final List<AppTenant> tenants;
  final List<AppPayment> payments;
  final List<AppNotification> notifications;
  final List<MaintenanceRequest> maintenanceRequests;
  final List<AppInvoice> invoices;
  final Map<String, dynamic> dashboardStats;
  final List<Map<String, dynamic>> leases;
  final bool isLoading;
  final String? error;

  const AppState({
    this.properties = const [],
    this.units = const [],
    this.tenants = const [],
    this.payments = const [],
    this.notifications = const [],
    this.maintenanceRequests = const [],
    this.invoices = const [],
    this.dashboardStats = const {},
    this.leases = const [],
    this.isLoading = false,
    this.error,
  });

  static const _keep = Object();

  AppState copyWith({
    List<AppProperty>? properties,
    List<AppUnit>? units,
    List<AppTenant>? tenants,
    List<AppPayment>? payments,
    List<AppNotification>? notifications,
    List<MaintenanceRequest>? maintenanceRequests,
    List<AppInvoice>? invoices,
    Map<String, dynamic>? dashboardStats,
    List<Map<String, dynamic>>? leases,
    bool? isLoading,
    Object? error = _keep,
  }) => AppState(
        properties: properties ?? this.properties,
        units: units ?? this.units,
        tenants: tenants ?? this.tenants,
        payments: payments ?? this.payments,
        notifications: notifications ?? this.notifications,
        maintenanceRequests: maintenanceRequests ?? this.maintenanceRequests,
        invoices: invoices ?? this.invoices,
        dashboardStats: dashboardStats ?? this.dashboardStats,
        leases: leases ?? this.leases,
        isLoading: isLoading ?? this.isLoading,
        error: error == _keep ? this.error : error as String?,
      );

  // ── Derived ────────────────────────────────────────────────────────────────

  List<AppUnit> unitsForProperty(String propertyId) =>
      units.where((u) => u.propertyId == propertyId).toList();

  int occupiedCount(String propertyId) =>
      unitsForProperty(propertyId).where((u) => u.status == UnitStatus.occupied).length;

  int totalUnits(String propertyId) => unitsForProperty(propertyId).length;

  int balance(String tenantId) {
    final tenant = tenants.firstWhere((t) => t.id == tenantId,
        orElse: () => AppTenant(
            id: '', name: '', phone: '', unitId: '', propertyId: '',
            unitName: '', propertyName: '', rentAmount: 0, leaseStart: '', leaseEnd: ''));
    if (tenant.id.isEmpty) return 0;
    // Collect all lease ids belonging to this tenant
    final tenantLeaseIds = leases
        .where((l) => l['tenant'].toString() == tenantId)
        .map((l) => l['id'].toString())
        .toSet();
    final now = DateTime.now();
    final paid = payments
        .where((p) => tenantLeaseIds.contains(p.leaseId) && p.status == 'Completed' &&
            p.date.month == now.month && p.date.year == now.year)
        .fold(0, (s, p) => s + p.amount);
    final bal = tenant.rentAmount - paid;
    return bal < 0 ? 0 : bal;
  }

  bool isPaid(String tenantId) => balance(tenantId) == 0;

  int get unreadNotifications => notifications.where((n) => !n.isRead).length;
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class AppNotifier extends StateNotifier<AppState> {
  final ApiService _api;

  AppNotifier(this._api) : super(const AppState());

  Future<void> loadAll() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final results = await Future.wait([
        _api.getProperties(),
        _api.getUnits(),
        _api.getLeases(),
        _api.getPayments(),
        _api.getDashboardStats(),
        _api.getNotifications(),
        _api.getMaintenanceRequests(),
        _api.getInvoices(),
      ]);

      state = state.copyWith(
        properties: (results[0] as List).map((j) => AppProperty.fromJson(j)).toList(),
        units: (results[1] as List).map((j) => AppUnit.fromJson(j)).toList(),
        tenants: (results[2] as List).map((j) => AppTenant.fromLease(j)).toList(),
        leases: (results[2] as List).map((j) => Map<String, dynamic>.from(j)).toList(),
        payments: (results[3] as List).map((j) => AppPayment.fromJson(j)).toList(),
        dashboardStats: results[4] as Map<String, dynamic>,
        notifications: (results[5] as List).map((j) => AppNotification.fromJson(j)).toList(),
        maintenanceRequests: (results[6] as List).map((j) => MaintenanceRequest.fromJson(j)).toList(),
        invoices: (results[7] as List).map((j) => AppInvoice.fromJson(j)).toList(),
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  // ── Properties ─────────────────────────────────────────────────────────────

  Future<void> addProperty(Map<String, dynamic> data) async {
    await _api.createProperty(data);
    await loadAll();
  }

  Future<void> addUnit(Map<String, dynamic> data) async {
    await _api.createUnit(data);
    await loadAll();
  }

  Future<bool> deleteProperty(String id) async {
    try {
      await _api.deleteProperty(id);
      state = state.copyWith(
        properties: state.properties.where((p) => p.id != id).toList(),
        units: state.units.where((u) => u.propertyId != id).toList(),
        tenants: state.tenants.where((t) => t.propertyId != id).toList(),
      );
      unawaited(loadAll());
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateProperty(String id, Map<String, dynamic> data) async {
    try {
      await _api.updateProperty(id, data);
      unawaited(loadAll());
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Tenants ─────────────────────────────────────────────────────────────────

  Future<void> addLease(Map<String, dynamic> data) async {
    await _api.createLease(data);
    await loadAll();
  }

  Future<void> createInvoice(Map<String, dynamic> data) async {
    await _api.createInvoice(data);
    await loadAll();
  }

  Future<void> markInvoicePaid(int id) async {
    await _api.markInvoicePaid(id);
    state = state.copyWith(
      invoices: state.invoices
          .map((inv) => inv.id == id ? inv.copyWith(status: 'paid') : inv)
          .toList(),
    );
  }

  // ── Payments ────────────────────────────────────────────────────────────────

  Future<void> recordPayment(Map<String, dynamic> data) async {
    await _api.createPayment(data);
    await loadAll();
  }

  // ── Notifications ────────────────────────────────────────────────────────────

  Future<void> markNotificationRead(int id) async {
    await _api.markNotificationRead(id);
    state = state.copyWith(
      notifications: state.notifications
          .map((n) => n.id == id
              ? AppNotification(id: n.id, title: n.title, message: n.message,
                  type: n.type, isRead: true, createdAt: n.createdAt)
              : n)
          .toList(),
    );
  }

  Future<void> markAllRead() async {
    await _api.markAllNotificationsRead();
    state = state.copyWith(
      notifications: state.notifications
          .map((n) => AppNotification(id: n.id, title: n.title, message: n.message,
              type: n.type, isRead: true, createdAt: n.createdAt))
          .toList(),
    );
  }

  // ── Maintenance ──────────────────────────────────────────────────────────────

  Future<void> addMaintenanceRequest(Map<String, dynamic> data) async {
    await _api.createMaintenanceRequest(data);
    await loadAll();
  }

  Future<void> resolveMaintenanceRequest(int id) async {
    await _api.resolveMaintenanceRequest(id);
    await loadAll();
  }

  Future<void> updateMaintenanceRequest(int id, Map<String, dynamic> data) async {
    await _api.updateMaintenanceRequest(id, data);
    state = state.copyWith(
      maintenanceRequests: state.maintenanceRequests.map((r) =>
          r.id == id ? r.copyWith(
            title: data['title'], description: data['description'],
            priority: data['priority'], status: data['status'],
          ) : r).toList(),
    );
  }

  Future<void> deleteMaintenanceRequest(int id) async {
    await _api.deleteMaintenanceRequest(id);
    state = state.copyWith(
      maintenanceRequests: state.maintenanceRequests.where((r) => r.id != id).toList(),
    );
  }

  Future<void> assignTenantToUnit(Map<String, dynamic> data) async {
    await _api.assignTenant(data);
    await loadAll();
  }

  // ── Legacy helpers (keep screens working) ────────────────────────────────────

  void addPropertyLocal(AppProperty p) =>
      state = state.copyWith(properties: [...state.properties, p]);

  void addTenantLocal(AppTenant t) =>
      state = state.copyWith(tenants: [...state.tenants, t]);

  void recordPaymentLocal(AppPayment p) =>
      state = state.copyWith(payments: [p, ...state.payments]);

  // ── Compat methods used by screens ───────────────────────────────────────────

  Future<void> addPropertyFromModel(AppProperty p) async {
    await _api.createProperty({
      'name': p.name,
      'address': p.location,
      'property_type': p.type.toLowerCase(),
      'total_units': p.totalUnits,
    });
    await loadAll();
  }

  Future<void> addUnitFromModel(AppUnit u) async {
    await _api.createUnit({
      'property': u.propertyId,
      'unit_number': u.name,
      'rent_amount': u.rentAmount,
      'is_occupied': false,
    });
    await loadAll();
  }

  Future<void> addTenant(AppTenant t) async {
    await _api.assignTenant({
      'unit_id': t.unitId,
      'full_name': t.name,
      'phone': t.phone,
      'email': t.email ?? '',
      'national_id': t.nationalId ?? '',
      'start_date': t.leaseStart,
      'end_date': t.leaseEnd,
      'monthly_rent': t.rentAmount,
      'deposit_amount': t.rentAmount,
    });
    await loadAll();
  }

  Future<bool> deleteTenant(String id) async {
    try {
      await _api.deleteTenant(id);
      state = state.copyWith(
        tenants: state.tenants.where((t) => t.id != id).toList(),
      );
      unawaited(loadAll());
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateTenant(String id, Map<String, dynamic> data) async {
    try {
      await _api.updateTenant(id, data);
      unawaited(loadAll());
      return true;
    } catch (_) {
      return false;
    }
  }

  void assignTenant({
    required String unitId,
    required String tenantId,
    required String tenantName,
    required String tenantPhone,
    required String leaseStart,
    required String leaseEnd,
  }) {
    // optimistic local update — loadAll will sync from server
    state = state.copyWith(
      units: state.units.map((u) {
        if (u.id != unitId) return u;
        return AppUnit(
          id: u.id, name: u.name, propertyId: u.propertyId,
          rentAmount: u.rentAmount, status: UnitStatus.occupied,
          tenantId: tenantId, tenantName: tenantName,
          tenantPhone: tenantPhone, leaseStart: leaseStart, leaseEnd: leaseEnd,
        );
      }).toList(),
    );
  }

  void updateUnit(AppUnit updated) {
    state = state.copyWith(
      units: state.units.map((u) => u.id == updated.id ? updated : u).toList(),
    );
  }

  Future<void> recordPaymentFromModel(AppPayment p) async {
    // p.leaseId already holds the lease DB id from AppPayment.fromJson
    final leaseId = p.leaseId;
    await _api.createPayment({
      'lease': leaseId,
      'amount': p.amount,
      'method': p.method.toLowerCase().replaceAll(' ', '_'),
    });
    await loadAll();
  }
}

// ── Provider ──────────────────────────────────────────────────────────────────

final themeModeProvider = StateProvider<ThemeMode>((_) => ThemeMode.system);

final appProvider = StateNotifierProvider<AppNotifier, AppState>(
  (ref) => AppNotifier(ref.read(apiServiceProvider)),
);
