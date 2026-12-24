import 'package:greencare/app/pharma_icon.dart';

import '../../../app/pharma_design.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../../app/pharmasuite_brand.dart';
import '../domain/dev_session.dart';
import 'dev_sessions_cubit.dart';

/// يعرض الحسابات الوهمية التي يصدرها خادم التطوير المحلي فقط.
class DevSessionsPage extends StatelessWidget {
  const DevSessionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: BlocBuilder<DevSessionsCubit, DevSessionsState>(
                builder: (context, state) {
                  if (state.isLoading) {
                    return const PharmaSkeletonPage();
                  }
                  if (state.error != null) {
                    return _LoadFailure(
                      message: strings.devSessionLoadFailed,
                      retryLabel: strings.retry,
                      onRetry: context.read<DevSessionsCubit>().load,
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _BrandMark(),
                      const SizedBox(height: 32),
                      Text(
                        strings.devDemoTitle,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        strings.devDemoMessage,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 24),
                      Expanded(
                        child: ListView.separated(
                          itemCount: state.sessions.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final session = state.sessions[index];
                            return _SessionCard(
                              session: session,
                              roleName: _roleName(strings, session.role),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _roleName(AppLocalizations strings, String role) => switch (role) {
    'customer' => strings.roleCustomer,
    'owner' => strings.roleOwner,
    'pharmacist' => strings.rolePharmacist,
    'cashier' => strings.roleCashier,
    'warehouse_employee' => strings.roleWarehouse,
    _ => strings.continueAs,
  };
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.session, required this.roleName});

  final DevSession session;
  final String roleName;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return PharmaGlassCard(
      child: ListTile(
        leading: const CircleAvatar(child: PharmaIcon(Icons.person_outline)),
        title: Text(roleName),
        subtitle: Text('${strings.continueAs} $roleName'),
        trailing: const PharmaIcon(Icons.arrow_forward),
        onTap: () => context.go(
          session.role == 'warehouse_employee' ? '/inventory' : '/suppliers',
          extra: session,
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return const PharmaSuiteBrand();
  }
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const PharmaIcon(Icons.cloud_off_outlined, size: 40),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        FilledButton.tonal(onPressed: onRetry, child: Text(retryLabel)),
      ],
    ),
  );
}
