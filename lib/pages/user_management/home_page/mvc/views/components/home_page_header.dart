import 'package:flutter/material.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/home_page_ui_models.dart';

/// Header: location chip on the left, settings on the right. No outline.
class HomePageHeader extends StatelessWidget {
  final UserLocationModel userLocation;
  final VoidCallback onLocationTap;
  final VoidCallback onSettingsTap;

  const HomePageHeader({
    super.key,
    required this.userLocation,
    required this.onLocationTap,
    required this.onSettingsTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final blue = theme.secondary;
    final hasLocation = userLocation.hasLocation;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 461.0),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 16.0, 8.0, 8.0),
          child: Row(
            children: [
              Flexible(
                child: InkWell(
                  onTap: onLocationTap,
                  borderRadius: BorderRadius.circular(20.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12.0, vertical: 8.0),
                    decoration: BoxDecoration(
                      color: blue.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(20.0),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          hasLocation
                              ? Icons.location_on_outlined
                              : Icons.location_off_outlined,
                          size: 18.0,
                          color: blue,
                        ),
                        const SizedBox(width: 6.0),
                        Flexible(
                          child: Text(
                            hasLocation
                                ? userLocation.displayLocation
                                : 'Set your location',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 14.0,
                              fontWeight: FontWeight.w600,
                              color: blue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: onSettingsTap,
                tooltip: 'Settings',
                icon: Icon(
                  Icons.settings_outlined,
                  size: 26.0,
                  color: theme.primaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
