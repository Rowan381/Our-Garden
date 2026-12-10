import 'package:flutter/material.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/index.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

/// Profile header: avatar, name + badge, settings, Messages pill.
/// Styled to match Home / Marketplace (Inter, no shadows, soft blue).
class ProfileHeader extends StatelessWidget {
  final String? currentUserPhoto;
  final String? currentUserDisplayName;

  /// Optional widget shown under the name (e.g. the trader level badge).
  final Widget? badge;

  const ProfileHeader({
    Key? key,
    this.currentUserPhoto,
    this.currentUserDisplayName,
    this.badge,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final blue = theme.secondary;
    final hasPhoto = currentUserPhoto != null && currentUserPhoto != '';

    final fallbackIcon = Icon(Icons.person, size: 40.0, color: blue);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 461.0),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 16.0, 8.0, 8.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Avatar
                  Container(
                    width: 72.0,
                    height: 72.0,
                    decoration: BoxDecoration(
                      color: blue.withOpacity(0.10),
                      shape: BoxShape.circle,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: hasPhoto
                        ? Image.network(
                            currentUserPhoto!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => fallbackIcon,
                          )
                        : fallbackIcon,
                  ),
                  const SizedBox(width: 16.0),

                  // Name + badge
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          (currentUserDisplayName == null ||
                                  currentUserDisplayName == '')
                              ? 'OurGarden User'
                              : currentUserDisplayName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 22.0,
                            fontWeight: FontWeight.w700,
                            color: theme.primaryText,
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(height: 6.0),
                          badge!,
                        ],
                      ],
                    ),
                  ),

                  // Settings
                  IconButton(
                    onPressed: () => context.pushNamed(AccountSettingsWidget.routeName),
                    tooltip: 'Settings',
                    icon: Icon(
                      Icons.settings_outlined,
                      size: 26.0,
                      color: theme.primaryText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16.0),

              // Messages
              Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () => context.goNamed('chat2MainNew'),
                    icon: const Icon(Icons.chat_bubble_outline_rounded,
                        size: 18.0),
                    label: Text(
                      'Messages',
                      style: GoogleFonts.inter(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: blue,
                      backgroundColor: blue.withOpacity(0.10),
                      padding: const EdgeInsets.symmetric(vertical: 12.0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.0),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}