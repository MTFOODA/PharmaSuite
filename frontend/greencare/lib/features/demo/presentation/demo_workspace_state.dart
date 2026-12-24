import 'package:flutter_bloc/flutter_bloc.dart';

/// إعدادات وأسماء أمثلة محلية لا تمنح صلاحيات أو تنشئ حسابات.
class DemoWorkspaceState {
  const DemoWorkspaceState({
    this.pharmacyName = '',
    this.radius = '20',
    this.members = const [],
    this.notifications = false,
  });
  final String pharmacyName;
  final String radius;
  final List<String> members;
  final bool notifications;
}

/// يدير إعدادات المعاينة المؤقتة فقط.
class DemoWorkspaceCubit extends Cubit<DemoWorkspaceState> {
  DemoWorkspaceCubit() : super(const DemoWorkspaceState());

  void saveSettings(String name, String radius) {
    emit(
      DemoWorkspaceState(
        pharmacyName: name,
        radius: radius,
        members: state.members,
        notifications: state.notifications,
      ),
    );
  }

  void addMember(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    emit(
      DemoWorkspaceState(
        pharmacyName: state.pharmacyName,
        radius: state.radius,
        members: [...state.members, trimmed],
        notifications: state.notifications,
      ),
    );
  }

  void setNotifications(bool enabled) {
    emit(
      DemoWorkspaceState(
        pharmacyName: state.pharmacyName,
        radius: state.radius,
        members: state.members,
        notifications: enabled,
      ),
    );
  }
}
