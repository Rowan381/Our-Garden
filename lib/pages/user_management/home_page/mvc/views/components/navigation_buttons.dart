import 'package:flutter/material.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:google_fonts/google_fonts.dart';

/// Ask Sage & Messages as two soft tiles side by side.
class NavigationButtons extends StatelessWidget {
  final VoidCallback onAskSageTap;
  final VoidCallback onMessagesTap;

  const NavigationButtons({
    super.key,
    required this.onAskSageTap,
    required this.onMessagesTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 461.0),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 8.0),
          child: Row(
            children: [
              Expanded(
                child: _NavTile(
                  title: 'Ask Sage',
                  subtitle: 'Plant questions',
                  icon: Icons.psychology_outlined,
                  onTap: onAskSageTap,
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: _NavTile(
                  title: 'Messages',
                  subtitle: 'Chats & trades',
                  icon: Icons.chat_bubble_outline_rounded,
                  onTap: onMessagesTap,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final blue = theme.secondary;

    return Material(
      color: blue.withOpacity(0.10),
      borderRadius: BorderRadius.circular(16.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.0),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 28.0, color: blue),
              const SizedBox(height: 12.0),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 16.0,
                  fontWeight: FontWeight.w600,
                  color: theme.primaryText,
                ),
              ),
              const SizedBox(height: 2.0),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: 13.0,
                  color: theme.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}