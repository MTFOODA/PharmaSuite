import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/account.dart';

enum AccountPhase { loading, signedOut, locked, ready, denied }

/// حالة الهوية مستقلة عن صفحات الصيدلية؛ لا يفعّل زر مخفي أو رابط مباشر صلاحيات الخادم.
class AccountState {
  const AccountState({
    this.phase = AccountPhase.loading,
    this.account,
    this.busy = false,
    this.error = false,
    this.biometricEnabled = false,
    this.biometricAvailable = false,
  });
  final AccountPhase phase;
  final AccountInfo? account;
  final bool busy, error, biometricEnabled, biometricAvailable;
}

class AccountCubit extends Cubit<AccountState> {
  AccountCubit(
    this.repository,
    this.vault, {
    this.loadTimeout = const Duration(seconds: 20),
  }) : super(const AccountState()) {
    _subscription = repository.sessionChanges.listen(
      (_) {
        if (!_authenticating &&
            !_restoring &&
            state.phase != AccountPhase.locked) {
          unawaited(load());
          if (state.biometricEnabled) {
            unawaited(vault.refresh().catchError((Object _) {}));
          }
        }
      },
      onError: (Object _, StackTrace _) {
        if (!isClosed && state.phase != AccountPhase.locked) {
          ++_generation;
          emit(const AccountState(phase: AccountPhase.denied, error: true));
        }
      },
    );
  }
  final AccountRepository repository;
  final BiometricSessionVault vault;
  final Duration loadTimeout;
  late final StreamSubscription<void> _subscription;
  int _generation = 0;
  bool _authenticating = false;
  bool _restoring = false;
  bool _requiresUnlock = false;
  Future<void> load({bool restore = false}) async {
    if (isClosed) return;
    if (restore) _restoring = true;
    final generation = ++_generation;
    try {
      final enabled = await vault.enabled().timeout(loadTimeout);
      final available = await vault.supported().timeout(
        loadTimeout,
        onTimeout: () => false,
      );
      // استرجاع الجلسة لا يتجاوز قفل البصمة الذي اختاره المستخدم قبل إغلاق التطبيق.
      if (_requiresUnlock && enabled) {
        if (!isClosed && generation == _generation) {
          emit(
            AccountState(
              phase: AccountPhase.locked,
              biometricEnabled: true,
              biometricAvailable: available,
            ),
          );
        }
        return;
      }
      if (!repository.hasSession) {
        if (!isClosed && generation == _generation) {
          emit(
            AccountState(
              phase: AccountPhase.signedOut,
              biometricEnabled: enabled,
              biometricAvailable: available,
            ),
          );
        }
        return;
      }
      final account = await repository.load().timeout(loadTimeout);
      if (!isClosed && generation == _generation) {
        emit(
          AccountState(
            phase: account.active ? AccountPhase.ready : AccountPhase.denied,
            account: account,
            biometricEnabled: enabled,
            biometricAvailable: available,
          ),
        );
      }
    } on Exception {
      if (!isClosed && generation == _generation) {
        emit(
          AccountState(
            phase: _requiresUnlock ? AccountPhase.locked : AccountPhase.denied,
            biometricEnabled: _requiresUnlock,
            error: true,
          ),
        );
      }
    } finally {
      if (restore) _restoring = false;
    }
  }

  Future<bool> _run(
    Future<void> Function() action, {
    bool unlockSession = false,
  }) async {
    if (isClosed || state.busy) return false;
    ++_generation;
    final previous = state;
    _authenticating = true;
    emit(
      AccountState(
        phase: previous.phase,
        account: previous.account,
        busy: true,
        biometricEnabled: previous.biometricEnabled,
        biometricAvailable: previous.biometricAvailable,
      ),
    );
    try {
      await action();
      if (unlockSession) _requiresUnlock = false;
      await load();
      return true;
    } on Exception {
      if (!isClosed) {
        if (!repository.hasSession && previous.phase != AccountPhase.locked) {
          await load();
          return false;
        }
        emit(
          AccountState(
            phase: previous.phase,
            account: previous.account,
            error: true,
            biometricEnabled: previous.biometricEnabled,
            biometricAvailable: previous.biometricAvailable,
          ),
        );
      }
      return false;
    } finally {
      _authenticating = false;
    }
  }

  Future<bool> signIn(String username, String password) => _run(() async {
    await repository.signIn(username, password);
    try {
      await vault.refresh();
    } on Exception {
      await vault.clear();
    }
  }, unlockSession: true);
  Future<bool> switchStaff(
    StaffSwitchRepository directory,
    String pharmacyId,
    StaffIdentity target,
    String password,
  ) => _run(() async {
    await directory.switchStaff(pharmacyId, target, password);
    if (vault is RememberedBiometricSignIn) return;
    // لا تنتقل بصمة المستخدم السابق إلى حساب زميله على الجهاز المشترك.
    try {
      await vault.clear();
    } on Exception {
      // عند فشل مسح الخزنة نغلق الجلسة الجديدة بدل ربطها بمفتاح موظف سابق.
      await repository.signOut();
      rethrow;
    }
  });
  Future<bool> google({bool link = false}) => _run(() async {
    if (!link && repository.hasSession) {
      // اختيار Google أو إلغاء المتصفح لا يمسح جلسة محفوظة ولا يتجاوز قفل البصمة.
      throw const FormatException('explicit_sign_out_required');
    }
    await repository.google(link: link);
  });
  Future<bool> unlock() => _run(vault.unlock, unlockSession: true);
  Future<bool> changePassword(String oldPassword, String newPassword) =>
      _run(() async {
        await repository.changePassword(oldPassword, newPassword);
        if (vault is! RememberedBiometricSignIn) await vault.clear();
      });
  Future<bool> setBiometrics(bool enabled) =>
      _run(enabled ? vault.enroll : vault.clear);
  Future<bool> signOut() => _run(() async {
    try {
      if (vault is! RememberedBiometricSignIn) await vault.clear();
    } on Exception {
      // إبطال جلسة الخادم يستمر حتى عند تعطل مفتاح خزنة الجهاز.
    }
    await repository.signOut();
    _requiresUnlock = false;
  });
  void lock() {
    if (state.phase == AccountPhase.ready &&
        state.biometricEnabled &&
        !state.busy) {
      ++_generation;
      _requiresUnlock = true;
      emit(
        AccountState(
          phase: AccountPhase.locked,
          biometricEnabled: true,
          biometricAvailable: state.biometricAvailable,
        ),
      );
    }
  }

  Future<bool> provision({
    required String requestId,
    required String username,
    required String email,
    required String password,
    required String role,
    String? pharmacyId,
    String? pharmacyName,
  }) => _run(
    () => repository.provision(
      requestId: requestId,
      username: username,
      email: email,
      password: password,
      role: role,
      pharmacyId: pharmacyId,
      pharmacyName: pharmacyName,
    ),
  );
  @override
  Future<void> close() async {
    ++_generation;
    await _subscription.cancel();
    return super.close();
  }
}
