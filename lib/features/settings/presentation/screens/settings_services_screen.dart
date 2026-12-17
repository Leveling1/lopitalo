import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:lopitalo/core/clinical/service_field.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/navigation/desktop_top_bar.dart';

import '../../domain/entities/settings_data.dart';
import '../bloc/settings_bloc.dart';
import '../widgets/settings_builder.dart';
import '../widgets/settings_feedback.dart';
import '../widgets/settings_service_field_sheet.dart';
import '../widgets/settings_service_sheet.dart';

class SettingsServicesScreen extends StatefulWidget {
  const SettingsServicesScreen({super.key});

  @override
  State<SettingsServicesScreen> createState() => _SettingsServicesScreenState();
}

class _SettingsServicesScreenState extends State<SettingsServicesScreen> {
  String? _serviceId;
  ServiceFieldKind? _kind;

  void _back() => setState(() {
    if (_kind != null) {
      _kind = null;
    } else {
      _serviceId = null;
    }
  });

  @override
  Widget build(BuildContext context) => SettingsBuilder(
    builder: (context, data) {
      final canConfigure = context.allows(AppAction.manageSettings);
      final service = data.services
          .where((s) => s.id == _serviceId)
          .firstOrNull;
      if (service != null &&
          canConfigure &&
          context.allows(AppAction.manageOrganization)) {
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (popped, _) {
            if (!popped) _back();
          },
          child: _ServiceConfiguration(
            service: service,
            kind: _kind,
            onBack: _back,
            onSelect: (kind) => setState(() => _kind = kind),
          ),
        );
      }
      return _ServicesList(
        services: data.services,
        onSelect: (service) {
          if (service.kind == 'care' && canConfigure) {
            setState(() {
              _serviceId = service.id;
              _kind = null;
            });
          } else {
            SettingsServiceSheet.open(context, service: service);
          }
        },
      );
    },
  );
}

class _ServicesList extends StatelessWidget {
  const _ServicesList({required this.services, required this.onSelect});

  final List<SettingsService> services;
  final ValueChanged<SettingsService> onSelect;

  @override
  Widget build(BuildContext context) {
    final canManage = context.allows(AppAction.manageOrganization);
    return AppPage(
      topBar: const AppTopBar(title: 'Services', leading: TopBarLeading.back),
      footer: FormFooter(
        children: [
          AccessGate(
            action: AppAction.manageOrganization,
            child: BlocBuilder<SettingsBloc, SettingsState>(
              buildWhen: (a, b) => a.actionStatus != b.actionStatus,
              builder: (context, state) => AppButton(
                label: 'Ajouter un service',
                isLoading: state.actionStatus == LoadStatus.loading,
                icon: AppIcons.add,
                onPressed: state.actionStatus == LoadStatus.loading
                    ? null
                    : () => SettingsServiceSheet.open(context),
              ),
            ),
          ),
        ],
      ),
      body: CenteredContent(
        child: ListView.builder(
          padding: const EdgeInsets.all(AppDimens.space16),
          itemCount: services.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) return const SettingsFeedback();
            final service = services[index - 1];
            return ListRow(
              leading: const AppIcon(AppIcons.hospital),
              title: service.name,
              subtitle: service.kindLabel,
              chevron: canManage,
              onTap: canManage ? () => onSelect(service) : null,
            );
          },
        ),
      ),
    );
  }
}

class _ServiceConfiguration extends StatelessWidget {
  const _ServiceConfiguration({
    required this.service,
    required this.kind,
    required this.onBack,
    required this.onSelect,
  });

  final SettingsService service;
  final ServiceFieldKind? kind;
  final VoidCallback onBack;
  final ValueChanged<ServiceFieldKind> onSelect;

  @override
  Widget build(BuildContext context) {
    final selected = kind;
    final vital = selected == ServiceFieldKind.vital;
    final title = selected == null
        ? service.name
        : vital
        ? 'Constantes'
        : 'Suivis cliniques';
    final actions = [
      if (selected == null)
        AppIconButton(
          icon: AppIcons.edit,
          label: 'Modifier le service',
          onPressed: () => SettingsServiceSheet.open(context, service: service),
        ),
    ];
    return AppPage(
      topBar: AppLayout.of(context).isDesktop
          ? DesktopTopBar(
              title: selected == null ? title : '$title · ${service.name}',
              extra: [
                AppIconButton(
                  icon: AppIcons.arrowLeft,
                  label: 'Retour',
                  onPressed: onBack,
                ),
                ...actions,
              ],
            )
          : AppTopBar(
              title: title,
              subtitle: selected == null ? service.kindLabel : service.name,
              leading: TopBarLeading.back,
              onLeading: onBack,
              actions: actions,
            ),
      footer: selected == null
          ? null
          : FormFooter(
              children: [
                BlocSelector<SettingsBloc, SettingsState, bool>(
                  selector: (state) => state.actionStatus == LoadStatus.loading,
                  builder: (context, saving) => AppButton(
                    label: vital
                        ? 'Ajouter une constante'
                        : 'Ajouter une rubrique',
                    icon: AppIcons.add,
                    onPressed: saving
                        ? null
                        : () => SettingsServiceFieldSheet.open(
                            context,
                            serviceId: service.id,
                            kind: selected,
                          ),
                  ),
                ),
              ],
            ),
      body: CenteredContent(
        child: selected == null
            ? ListView(
                padding: const EdgeInsets.all(AppDimens.space16),
                children: [
                  const SettingsFeedback(),
                  ListRow(
                    leading: const AppIcon(AppIcons.pulse),
                    title: 'Constantes',
                    chevron: true,
                    onTap: () => onSelect(ServiceFieldKind.vital),
                  ),
                  ListRow(
                    leading: const AppIcon(AppIcons.edit),
                    title: 'Suivis cliniques',
                    chevron: true,
                    onTap: () => onSelect(ServiceFieldKind.followup),
                  ),
                ],
              )
            : _ServiceFieldsList(service: service, kind: selected),
      ),
    );
  }
}

class _ServiceFieldsList extends StatelessWidget {
  const _ServiceFieldsList({required this.service, required this.kind});
  final SettingsService service;
  final ServiceFieldKind kind;

  @override
  Widget build(BuildContext context) {
    final fields = service.fields[kind] ?? const <ServiceField>[];
    return ListView.builder(
      key: ValueKey(kind),
      padding: const EdgeInsets.all(AppDimens.space16),
      itemCount: fields.isEmpty ? 2 : fields.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) return const SettingsFeedback();
        if (fields.isEmpty) {
          return const EmptyState(
            icon: AppIcons.edit,
            title: 'Aucun champ configuré',
          );
        }
        final field = fields[index - 1];
        return ListRow(
          title: field.label,
          subtitle: field.enabled
              ? (field.unit.isEmpty ? null : field.unit)
              : 'Absent de la saisie',
          chevron: true,
          onTap: () => SettingsServiceFieldSheet.open(
            context,
            serviceId: service.id,
            kind: kind,
            field: field,
          ),
        );
      },
    );
  }
}
