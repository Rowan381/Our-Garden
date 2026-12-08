import 'package:editing/pages/user_management/home_page/home_page_widget_alias.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'account_settings_model.dart';
export 'account_settings_model.dart';

class AccountSettingsWidget extends StatefulWidget {
  const AccountSettingsWidget({super.key});

  static String routeName = 'AccountSettings';
  static String routePath = '/accountSettings';

  @override
  State<AccountSettingsWidget> createState() => _AccountSettingsWidgetState();
}

class _AccountSettingsWidgetState extends State<AccountSettingsWidget> {
  late AccountSettingsModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => AccountSettingsModel());
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    GoRouter.of(context).prepareAuthEvent();
    await authManager.signOut();
    GoRouter.of(context).clearRedirectLocation();
    context.goNamedAuth(LandingPageWidget.routeName, context.mounted);
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: WillPopScope(
        onWillPop: () async => false,
        child: Scaffold(
          key: scaffoldKey,
          backgroundColor: theme.secondaryBackground,
          appBar: AppBar(
            backgroundColor: theme.secondaryBackground,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            elevation: 0.0,
            centerTitle: true,
            leading: IconButton(
              tooltip: 'Back',
              icon: Icon(Icons.arrow_back_rounded,
                  color: theme.primaryText, size: 24.0),
              onPressed: () => context.pushNamed(UserProfileWidget.routeName),
            ),
            title: Text(
              'Settings',
              style: GoogleFonts.inter(
                fontSize: 18.0,
                fontWeight: FontWeight.w600,
                color: theme.primaryText,
              ),
            ),
          ),
          body: SafeArea(
            top: true,
            child: SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 461.0),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 32.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildProfileRow(context),
                        const SizedBox(height: 24.0),
                        _SettingsGroup(children: [
                          _SettingsRow(
                            icon: Icons.person_outline_rounded,
                            label: 'Edit Profile',
                            onTap: () => context
                                .pushNamed(EditProfilePageWidget.routeName),
                          ),
                          _SettingsRow(
                            icon: Icons.notifications_none_rounded,
                            label: 'Notifications',
                            onTap: () => context
                                .pushNamed(EditNotifSettingsWidget.routeName),
                          ),
                          _SettingsRow(
                            icon: Icons.manage_accounts_outlined,
                            label: 'Account Details',
                            onTap: () => context
                                .pushNamed(AccountDetailsWidget.routeName),
                          ),
                        ]),
                        const SizedBox(height: 16.0),
                        _SettingsGroup(children: [
                          _SettingsRow(
                            icon: Icons.tour_outlined,
                            label: 'Take a Tour',
                            onTap: () => context.pushNamed(
                              HomePageWidget.routeName,
                              queryParameters: {
                                'onTour': serializeParam(true, ParamType.bool),
                              }.withoutNulls,
                            ),
                          ),
                          _SettingsRow(
                            icon: Icons.chat_bubble_outline_rounded,
                            label: 'Give Us Feedback',
                            onTap: () => context
                                .pushNamed(FeedbackFormWidget.routeName),
                          ),
                          _SettingsRow(
                            icon: Icons.description_outlined,
                            label: 'Terms of Service',
                            onTap: () => context
                                .pushNamed(TermsServicesWidget.routeName),
                          ),
                        ]),
                        const SizedBox(height: 16.0),
                        _SettingsGroup(children: [
                          _SettingsRow(
                            icon: Icons.logout_rounded,
                            label: 'Sign Out',
                            color: theme.error,
                            showChevron: false,
                            onTap: _signOut,
                          ),
                        ]),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileRow(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final blue = theme.secondary;
    final fallback = Icon(Icons.person, size: 36.0, color: blue);

    return AuthUserStreamWidget(
      builder: (context) {
        final hasPhoto = currentUserPhoto != '';
        final name = currentUserDisplayName != ''
            ? currentUserDisplayName
            : 'OurGarden User';

        return Row(
          children: [
            Container(
              width: 64.0,
              height: 64.0,
              decoration: BoxDecoration(
                color: blue.withOpacity(0.10),
                shape: BoxShape.circle,
              ),
              clipBehavior: Clip.antiAlias,
              child: hasPhoto
                  ? Image.network(
                      currentUserPhoto,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => fallback,
                    )
                  : fallback,
            ),
            const SizedBox(width: 16.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 18.0,
                      fontWeight: FontWeight.w700,
                      color: theme.primaryText,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    currentUserEmail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 14.0,
                      color: theme.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A rounded group of rows on a soft blue background, with thin dividers.
class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final blue = FlutterFlowTheme.of(context).secondary;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(Divider(
          height: 1.0,
          thickness: 1.0,
          indent: 52.0,
          color: blue.withOpacity(0.12),
        ));
      }
      rows.add(children[i]);
    }

    return Material(
      color: blue.withOpacity(0.06),
      borderRadius: BorderRadius.circular(16.0),
      clipBehavior: Clip.antiAlias,
      child: Column(mainAxisSize: MainAxisSize.min, children: rows),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
    this.showChevron = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final iconColor = color ?? theme.secondary;
    final textColor = color ?? theme.primaryText;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        child: Row(
          children: [
            Icon(icon, size: 22.0, color: iconColor),
            const SizedBox(width: 14.0),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 16.0,
                  fontWeight: FontWeight.w500,
                  color: textColor,
                ),
              ),
            ),
            if (showChevron)
              Icon(Icons.chevron_right_rounded,
                  size: 22.0, color: theme.secondaryText),
          ],
        ),
      ),
    );
  }
}