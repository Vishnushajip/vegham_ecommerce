import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/responsive/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/dropdowns/app_dropdown.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/inputs/app_segmented_control.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../../core/widgets/loaders/app_loading.dart';
import '../../../../core/widgets/motion/app_fade_in.dart';
import '../../../../core/widgets/states/app_states.dart';
import '../../../auth/viewmodels/auth_viewmodel.dart';
import '../../../shared/models/domain_models.dart';
import '../models/iam_models.dart';
import '../viewmodels/team_viewmodel.dart';
import '../widgets/member_form_dialog.dart';
import '../widgets/role_editor_dialog.dart';
import '../widgets/team_dialogs.dart';

enum _TeamTab { members, roles }

class AdminTeamView extends ConsumerStatefulWidget {
  const AdminTeamView({super.key});

  @override
  ConsumerState<AdminTeamView> createState() => _AdminTeamViewState();
}

class _AdminTeamViewState extends ConsumerState<AdminTeamView> {
  final _scrollController = ScrollController();
  _TeamTab? _tab;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    Future.microtask(() {
      if (!mounted) return;
      ref.read(teamRolesProvider.future).ignore();
      ref.read(iamCatalogProvider.future).ignore();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  AppUser? get _user => ref.read(authProvider).user;

  bool _can(String permission) => _user?.can(permission) ?? false;

  void _onScroll() {
    if (_tab != _TeamTab.members || !_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.maxScrollExtent <= 0) return;
    if (position.pixels >=
        position.maxScrollExtent * AppConfig.paginationPrefetchThreshold) {
      ref.read(teamMembersProvider.notifier).loadMore();
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    AppSnackbar.show(context, AppException.describe(error), isError: true);
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    AppSnackbar.show(context, message, isSuccess: true);
  }

  Future<List<TeamRole>?> _loadRoles() async {
    try {
      return await ref.read(teamRolesProvider.future);
    } catch (error) {
      _showError(error);
      return null;
    }
  }

  Future<PermissionCatalog?> _loadCatalog() async {
    try {
      return await ref.read(iamCatalogProvider.future);
    } catch (error) {
      _showError(error);
      return null;
    }
  }

  Future<void> _addMember() async {
    final roles = await _loadRoles();
    if (roles == null || !mounted) return;
    final result = await MemberFormDialog.show(
      context,
      roles: roles,
      canAssignSuperAdmin: _user?.isSuperAdmin ?? false,
      canChangeUsername: true,
    );
    if (result == null || !mounted) return;
    try {
      final created = await ref
          .read(teamMembersProvider.notifier)
          .create(result.payload, roles: result.roles);
      if (!mounted) return;
      await CredentialsDialog.show(
        context,
        title: 'Sign-in created',
        name: created.member.name,
        credentials: created.credentials,
      );
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _editMember(TeamMember member) async {
    final roles = await _loadRoles();
    if (roles == null || !mounted) return;
    final result = await MemberFormDialog.show(
      context,
      roles: roles,
      member: member,
      canAssignSuperAdmin: _user?.isSuperAdmin ?? false,
      canChangeUsername: _can('users.manage'),
    );
    if (result == null || !mounted) return;
    try {
      await ref
          .read(teamMembersProvider.notifier)
          .save(
            member,
            result.payload,
            roles: result.payload.containsKey('roleIds') ? result.roles : null,
          );
      _showSuccess('${member.name} was updated.');
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _toggleMember(TeamMember member) async {
    final activate = !member.isActive;
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: activate ? 'Restore access' : 'Suspend access',
      message: activate
          ? '${member.name} will be able to sign in again.'
          : '${member.name} will be signed out and cannot sign in until you restore access.',
      confirmLabel: activate ? 'Restore' : 'Suspend',
      isDestructive: !activate,
      icon: activate ? AppIcons.activate : AppIcons.blocked,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(teamMembersProvider.notifier).setActive(member, activate);
      _showSuccess(
        activate
            ? '${member.name} can sign in again.'
            : '${member.name} was suspended.',
      );
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _resetPassword(TeamMember member) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Reset password',
      message:
          '${member.name} gets a new temporary password and is signed out '
          'everywhere. Their current password stops working.',
      confirmLabel: 'Reset password',
      icon: AppIcons.resetPassword,
    );
    if (!confirmed || !mounted) return;
    try {
      final credentials = await ref
          .read(teamMembersProvider.notifier)
          .resetPassword(member);
      if (!mounted) return;
      await CredentialsDialog.show(
        context,
        title: 'New temporary password',
        name: member.name,
        credentials: credentials,
      );
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _revokeSessions(TeamMember member) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Sign out everywhere',
      message: '${member.name} will be signed out on every device.',
      confirmLabel: 'Sign out',
      icon: AppIcons.signOut,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(teamMembersProvider.notifier).revokeSessions(member);
      _showSuccess('${member.name} was signed out on every device.');
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _deleteMember(TeamMember member) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Delete team member',
      message:
          "Delete ${member.name}'s sign-in permanently? This cannot be undone.",
      confirmLabel: 'Delete',
      isDestructive: true,
      icon: AppIcons.delete,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(teamMembersProvider.notifier).delete(member);
      _showSuccess('${member.name} was removed from the team.');
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _createRole() async {
    final catalog = await _loadCatalog();
    if (catalog == null || !mounted) return;
    final payload = await RoleEditorDialog.show(context, catalog: catalog);
    if (payload == null || !mounted) return;
    try {
      final role = await ref.read(teamRolesProvider.notifier).create(payload);
      _showSuccess('${role.name} was created.');
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _editRole(TeamRole role) async {
    final catalog = await _loadCatalog();
    if (catalog == null || !mounted) return;
    final payload = await RoleEditorDialog.show(
      context,
      catalog: catalog,
      role: role,
    );
    if (payload == null || !mounted) return;
    try {
      final saved = await ref
          .read(teamRolesProvider.notifier)
          .save(role, payload);
      _showSuccess('${saved.name} was saved.');
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _duplicateRole(TeamRole role) async {
    try {
      final copy = await ref.read(teamRolesProvider.notifier).duplicate(role);
      _showSuccess('${copy.name} was created.');
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _toggleRole(TeamRole role) async {
    final activate = !role.isActive;
    if (!activate) {
      final confirmed = await AppConfirmationDialog.show(
        context: context,
        title: 'Turn off ${role.name}',
        message: role.memberCount == 0
            ? 'The role stays saved but cannot be assigned until you turn it on.'
            : '${role.memberCount} ${role.memberCount == 1 ? 'person loses' : 'people lose'} this access until you turn it back on.',
        confirmLabel: 'Turn off',
        isDestructive: true,
        icon: AppIcons.deactivate,
      );
      if (!confirmed || !mounted) return;
    }
    try {
      await ref.read(teamRolesProvider.notifier).save(role, {
        'isActive': activate,
      });
      _showSuccess(
        activate ? '${role.name} is on.' : '${role.name} was turned off.',
      );
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _deleteRole(TeamRole role, List<TeamRole> roles) async {
    String? reassignTo;
    var removeFromMembers = false;
    if (role.memberCount == 0) {
      final confirmed = await AppConfirmationDialog.show(
        context: context,
        title: 'Delete ${role.name}',
        message: 'Nobody has this role. Delete it permanently?',
        confirmLabel: 'Delete role',
        isDestructive: true,
        icon: AppIcons.delete,
      );
      if (!confirmed) return;
    } else {
      final request = await DeleteRoleDialog.show(
        context,
        role: role,
        alternatives: [
          for (final item in roles)
            if (item.id != role.id &&
                item.isActive &&
                !item.isPending &&
                (!item.isSystem ||
                    (item.isSuperAdmin && (_user?.isSuperAdmin ?? false))))
              item,
        ],
      );
      if (request == null) return;
      reassignTo = request.reassignToRoleId;
      removeFromMembers = request.removeFromMembers;
    }
    if (!mounted) return;
    try {
      await ref
          .read(teamRolesProvider.notifier)
          .delete(
            role,
            reassignToRoleId: reassignTo,
            removeFromMembers: removeFromMembers,
          );
      _showSuccess('${role.name} was deleted.');
    } catch (error) {
      _showError(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider.select((state) => state.user));
    final canMembers = user?.can('users.view') ?? false;
    final canRoles = user?.can('roles.view') ?? false;
    final tab = _tab ?? (canMembers ? _TeamTab.members : _TeamTab.roles);
    final isMobile = AppBreakpoints.isMobile(context);
    final gap = isMobile ? AppSpacing.sm : AppSpacing.md;

    final Widget? primaryAction = switch (tab) {
      _TeamTab.members when user?.can('users.create') ?? false => AppButton(
        label: isMobile ? 'Add' : 'Add member',
        icon: AppIcons.addUser,
        onPressed: _addMember,
      ),
      _TeamTab.roles when user?.can('roles.create') ?? false => AppButton(
        label: isMobile ? 'New' : 'New role',
        icon: AppIcons.add,
        onPressed: _createRole,
      ),
      _ => null,
    };

    Future<void> refresh() async {
      if (tab == _TeamTab.members) {
        await ref.read(teamMembersProvider.notifier).refresh();
      } else {
        await ref.read(teamRolesProvider.notifier).refresh();
      }
    }

    return AppRefreshIndicator(
      onRefresh: refresh,
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: 'Team & Roles',
                subtitle: 'Give people their own sign-in and only the pages they need',
                icon: AppIcons.roles,
                tone: AppTone.violet,
                inlineTrailingOnMobile: true,
                trailing: primaryAction,
              ),
              SizedBox(height: gap),
              if (canMembers && canRoles) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: AppSegmentedControl<_TeamTab>(
                    segments: const [
                      AppSegment(_TeamTab.members, 'Members'),
                      AppSegment(_TeamTab.roles, 'Roles'),
                    ],
                    selected: tab,
                    onChanged: (value) => setState(() => _tab = value),
                    expand: isMobile,
                  ),
                ),
                SizedBox(height: gap),
              ],
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                child: tab == _TeamTab.members
                    ? _MembersPanel(
                        key: const ValueKey('members'),
                        currentUid: user?.uid ?? '',
                        actorIsSuperAdmin: user?.isSuperAdmin ?? false,
                        can: (permission) => user?.can(permission) ?? false,
                        onEdit: _editMember,
                        onToggle: _toggleMember,
                        onResetPassword: _resetPassword,
                        onRevokeSessions: _revokeSessions,
                        onDelete: _deleteMember,
                      )
                    : _RolesPanel(
                        key: const ValueKey('roles'),
                        actorIsSuperAdmin: user?.isSuperAdmin ?? false,
                        can: (permission) => user?.can(permission) ?? false,
                        onCreate: _createRole,
                        onEdit: _editRole,
                        onDuplicate: _duplicateRole,
                        onToggle: _toggleRole,
                        onDelete: _deleteRole,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

typedef _Can = bool Function(String permission);

class _MembersPanel extends ConsumerWidget {
  const _MembersPanel({
    super.key,
    required this.currentUid,
    required this.actorIsSuperAdmin,
    required this.can,
    required this.onEdit,
    required this.onToggle,
    required this.onResetPassword,
    required this.onRevokeSessions,
    required this.onDelete,
  });

  final String currentUid;
  final bool actorIsSuperAdmin;
  final _Can can;
  final ValueChanged<TeamMember> onEdit;
  final ValueChanged<TeamMember> onToggle;
  final ValueChanged<TeamMember> onResetPassword;
  final ValueChanged<TeamMember> onRevokeSessions;
  final ValueChanged<TeamMember> onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(teamMembersProvider);
    final notifier = ref.read(teamMembersProvider.notifier);
    final roles = ref.watch(teamRolesProvider).valueOrNull ?? const [];
    final isMobile = AppBreakpoints.isMobile(context);

    final search = AppSearchField(
      hint: 'Search name, username or email',
      initialValue: state.search,
      onChanged: notifier.setSearch,
      maxWidth: 340,
    );
    final status = AppDropdown<String>(
      hint: 'Any status',
      items: const [
        AppDropdownItem(value: 'ACTIVE', label: 'Active'),
        AppDropdownItem(value: 'SUSPENDED', label: 'Suspended'),
      ],
      value: state.status,
      allowClear: true,
      onChanged: notifier.setStatus,
      maxWidth: 220,
    );
    final role = AppDropdown<String>(
      hint: 'Any role',
      items: [
        for (final item in roles)
          if (!item.isPending)
            AppDropdownItem(value: item.id, label: item.name),
      ],
      value: state.roleId,
      allowClear: true,
      searchable: roles.length > 6,
      onChanged: notifier.setRole,
      maxWidth: 240,
    );

    final Widget body;
    if (state.isLoading) {
      body = const AppSkeletonCards(count: 6, height: 200, minItemWidth: 320);
    } else if (state.errorMessage != null) {
      body = AppError(message: state.errorMessage!, onRetry: notifier.refresh);
    } else if (state.items.isEmpty) {
      body = AppEmpty(
        title: state.hasFilters ? 'No matching members' : 'No team members yet',
        message: state.hasFilters
            ? 'Try a different search or filter.'
            : 'Add people and choose which admin pages they can open.',
        icon: AppIcons.team,
      );
    } else {
      body = AppFadeIn(
        child: AppResponsiveGrid(
          minItemWidth: 320,
          maxColumns: 3,
          children: [
            for (final member in state.items)
              _MemberCard(
                member: member,
                isSelf: member.uid == currentUid,
                actorIsSuperAdmin: actorIsSuperAdmin,
                can: can,
                onEdit: () => onEdit(member),
                onToggle: () => onToggle(member),
                onResetPassword: () => onResetPassword(member),
                onRevokeSessions: () => onRevokeSessions(member),
                onDelete: () => onDelete(member),
              ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isMobile) ...[
          search,
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(child: status),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: role),
            ],
          ),
        ] else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              SizedBox(width: 340, child: search),
              SizedBox(width: 220, child: status),
              SizedBox(width: 240, child: role),
            ],
          ),
        const SizedBox(height: AppSpacing.md),
        body,
        if (state.isLoadingMore || state.loadMoreError)
          AppPaginationLoader(
            hasError: state.loadMoreError,
            onRetry: notifier.loadMore,
          )
        else if (state.hasMore && !state.isLoading) ...[
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: AppButton(
              label: 'Load more',
              variant: AppButtonVariant.ghost,
              icon: AppIcons.chevronDown,
              onPressed: notifier.loadMore,
            ),
          ),
        ],
      ],
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.member,
    required this.isSelf,
    required this.actorIsSuperAdmin,
    required this.can,
    required this.onEdit,
    required this.onToggle,
    required this.onResetPassword,
    required this.onRevokeSessions,
    required this.onDelete,
  });

  final TeamMember member;
  final bool isSelf;
  final bool actorIsSuperAdmin;
  final _Can can;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onResetPassword;
  final VoidCallback onRevokeSessions;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final manageable =
        !member.isPending && (!member.isSuperAdmin || actorIsSuperAdmin);
    final subtitle = [
      if (member.jobTitle.isNotEmpty) member.jobTitle,
      if (member.username.isNotEmpty) '@${member.username}',
    ].join(' · ');
    final lastSeen = member.isPending
        ? 'Creating sign-in…'
        : member.lastLoginAt == null
        ? 'Has not signed in yet'
        : 'Last signed in ${AppFormatters.relative(member.lastLoginAt)}';

    final iconActions = <Widget>[
      if (manageable && !isSelf && can('users.manage')) ...[
        AppIconButton(
          icon: AppIcons.resetPassword,
          tooltip: 'Reset password',
          size: 38,
          onPressed: onResetPassword,
        ),
        AppIconButton(
          icon: AppIcons.signOut,
          tooltip: 'Sign out everywhere',
          size: 38,
          onPressed: onRevokeSessions,
        ),
      ],
      if (manageable &&
          !isSelf &&
          can(member.isActive ? 'users.deactivate' : 'users.activate'))
        AppIconButton(
          icon: member.isActive ? AppIcons.blocked : AppIcons.activate,
          tooltip: member.isActive ? 'Suspend access' : 'Restore access',
          color: member.isActive ? AppColors.warning : AppColors.success,
          backgroundColor: member.isActive
              ? AppColors.warningSurface
              : AppColors.successSurface,
          size: 38,
          onPressed: onToggle,
        ),
      if (manageable && !isSelf && can('users.delete'))
        AppIconButton(
          icon: AppIcons.delete,
          tooltip: 'Delete member',
          color: AppColors.error,
          backgroundColor: AppColors.errorSurface,
          size: 38,
          onPressed: onDelete,
        ),
    ];
    final canEdit = manageable && can('users.edit');

    return AnimatedOpacity(
      opacity: member.isPending ? 0.6 : 1,
      duration: const Duration(milliseconds: 200),
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppAvatar(
                  initials: AppFormatters.initials(member.name),
                  size: 46,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              member.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.heading,
                            ),
                          ),
                          if (isSelf) ...[
                            const SizedBox(width: 6),
                            const _Tag(label: 'You'),
                          ],
                        ],
                      ),
                      if (subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.hint,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                AppStatusBadge(
                  label: member.isActive ? 'Active' : 'Suspended',
                  tone: member.isActive
                      ? AppBadgeTone.success
                      : AppBadgeTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (member.isSuperAdmin)
                  const _RoleChip(label: 'Super Admin', highlighted: true)
                else if (member.roles.isEmpty)
                  const _RoleChip(label: 'No role', muted: true)
                else
                  for (final role in member.roles)
                    _RoleChip(label: role.name, muted: !role.isActive),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppIcon(AppIcons.history, size: 14),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        lastSeen,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.hint,
                      ),
                    ),
                  ],
                ),
                if (member.mustChangePassword && !member.isPending)
                  const AppStatusBadge(
                    label: 'New password pending',
                    tone: AppBadgeTone.warning,
                    showDot: false,
                  ),
              ],
            ),
            if (canEdit || iconActions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: canEdit
                        ? AppFittedButton(
                            label: 'Edit access',
                            shortLabel: 'Edit',
                            icon: AppIcons.editUser,
                            variant: AppButtonVariant.outlined,
                            height: 38,
                            onPressed: onEdit,
                          )
                        : const SizedBox.shrink(),
                  ),
                  for (final action in iconActions) ...[
                    const SizedBox(width: AppSpacing.xs),
                    action,
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RolesPanel extends ConsumerWidget {
  const _RolesPanel({
    super.key,
    required this.actorIsSuperAdmin,
    required this.can,
    required this.onCreate,
    required this.onEdit,
    required this.onDuplicate,
    required this.onToggle,
    required this.onDelete,
  });

  final bool actorIsSuperAdmin;
  final _Can can;
  final VoidCallback onCreate;
  final ValueChanged<TeamRole> onEdit;
  final ValueChanged<TeamRole> onDuplicate;
  final ValueChanged<TeamRole> onToggle;
  final void Function(TeamRole role, List<TeamRole> roles) onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roles = ref.watch(teamRolesProvider);
    return roles.when(
      loading: () =>
          const AppSkeletonCards(count: 6, height: 230, minItemWidth: 320),
      error: (error, _) => AppError(
        message: AppException.describe(error),
        onRetry: () => ref.read(teamRolesProvider.notifier).refresh(),
      ),
      data: (items) => AppFadeIn(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _RolesIntro(),
            const SizedBox(height: AppSpacing.md),
            AppResponsiveGrid(
              minItemWidth: 320,
              maxColumns: 3,
              children: [
                for (final role in items)
                  _RoleCard(
                    role: role,
                    actorIsSuperAdmin: actorIsSuperAdmin,
                    can: can,
                    onEdit: () => onEdit(role),
                    onDuplicate: () => onDuplicate(role),
                    onToggle: () => onToggle(role),
                    onDelete: () => onDelete(role, items),
                  ),
                if (can('roles.create')) _NewRoleCard(onTap: onCreate),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RolesIntro extends StatelessWidget {
  const _RolesIntro();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.violetSurface,
        borderRadius: AppRadius.lgAll,
      ),
      child: Row(
        children: [
          const AppIcon(AppIcons.permissions, size: 28),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'A role is a set of pages and actions, such as "Analytics only" '
              'or "Shops with approvals". Each person gets the combined access '
              'of every role they hold.',
              style: AppFonts.note.copyWith(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.role,
    required this.actorIsSuperAdmin,
    required this.can,
    required this.onEdit,
    required this.onDuplicate,
    required this.onToggle,
    required this.onDelete,
  });

  final TeamRole role;
  final bool actorIsSuperAdmin;
  final _Can can;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final pages = AdminPage.pagesGrantedBy(role.permissions);
    final editable = !role.isSystem && !role.isPending;
    final iconActions = <Widget>[
      if (!role.isPending && !role.isSuperAdmin && can('roles.create'))
        AppIconButton(
          icon: AppIcons.copy,
          tooltip: 'Duplicate role',
          size: 38,
          onPressed: onDuplicate,
        ),
      if (editable && can('roles.edit'))
        AppIconButton(
          icon: role.isActive ? AppIcons.deactivate : AppIcons.activate,
          tooltip: role.isActive ? 'Turn off role' : 'Turn on role',
          color: role.isActive ? AppColors.warning : AppColors.success,
          backgroundColor: role.isActive
              ? AppColors.warningSurface
              : AppColors.successSurface,
          size: 38,
          onPressed: onToggle,
        ),
      if (editable && can('roles.delete'))
        AppIconButton(
          icon: AppIcons.delete,
          tooltip: 'Delete role',
          color: AppColors.error,
          backgroundColor: AppColors.errorSurface,
          size: 38,
          onPressed: onDelete,
        ),
    ];
    final canEdit = editable && can('roles.edit');

    final badge = role.isSystem
        ? const AppStatusBadge(
            label: 'Protected',
            tone: AppBadgeTone.neutral,
            showDot: false,
          )
        : !role.isActive
        ? const AppStatusBadge(label: 'Off', tone: AppBadgeTone.warning)
        : role.isPreset
        ? const AppStatusBadge(
            label: 'Preset',
            tone: AppBadgeTone.info,
            showDot: false,
          )
        : null;

    return AnimatedOpacity(
      opacity: role.isPending ? 0.6 : (role.isActive ? 1 : 0.8),
      duration: const Duration(milliseconds: 200),
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppIconBubble(
                  icon: role.isSuperAdmin ? AppIcons.crown : AppIcons.roles,
                  tone: role.isSystem ? AppTone.amber : AppTone.violet,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        role.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.heading,
                      ),
                      Text(
                        role.isPending
                            ? 'Saving…'
                            : '${role.memberCount} ${role.memberCount == 1 ? 'member' : 'members'}',
                        style: AppFonts.hint,
                      ),
                    ],
                  ),
                ),
                ?badge,
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 40,
              child: Text(
                role.description.isEmpty ? 'No description' : role.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.note,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: pages.isEmpty
                  ? const [_RoleChip(label: 'No admin pages', muted: true)]
                  : [
                      for (final page in pages)
                        _RoleChip(label: AdminPage.labelFor(page)),
                    ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${role.permissions.length} permissions',
              style: AppFonts.hint,
            ),
            if (canEdit || iconActions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: canEdit
                        ? AppFittedButton(
                            label: 'Edit permissions',
                            shortLabel: 'Edit',
                            icon: AppIcons.edit,
                            variant: AppButtonVariant.outlined,
                            height: 38,
                            onPressed: onEdit,
                          )
                        : const SizedBox.shrink(),
                  ),
                  for (final action in iconActions) ...[
                    const SizedBox(width: AppSpacing.xs),
                    action,
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NewRoleCard extends StatelessWidget {
  const _NewRoleCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      color: AppColors.surfaceSunken,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: SizedBox(
        height: 182,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AppIconBubble(
              icon: AppIcons.add,
              tone: AppTone.violet,
              size: 52,
              circle: true,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('Create a role', style: AppFonts.heading),
            const SizedBox(height: 4),
            Text(
              'Pick the pages and actions, for example analytics only.',
              textAlign: TextAlign.center,
              style: AppFonts.hint,
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({
    required this.label,
    this.highlighted = false,
    this.muted = false,
  });

  final String label;
  final bool highlighted;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = highlighted
        ? (AppColors.amberSurface, AppColors.amber)
        : muted
        ? (AppColors.surfaceMuted, AppColors.textMuted)
        : (AppColors.violetSurface, AppColors.violet);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(
        label,
        style: AppFonts.hint.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(
        label,
        style: AppFonts.hint.copyWith(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
