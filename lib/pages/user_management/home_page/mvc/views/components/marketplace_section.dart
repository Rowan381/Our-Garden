import 'package:flutter/material.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:google_fonts/google_fonts.dart';

/// Marketplace section: plain heading + empty state, no box.
class MarketplaceSection extends StatelessWidget {
  final bool hasLocation;
  final VoidCallback onMarketplaceTap;

  const MarketplaceSection({
    super.key,
    required this.hasLocation,
    required this.onMarketplaceTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final blue = theme.secondary;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 461.0),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 24.0, 16.0, 8.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Produce Near You',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 20.0,
                  fontWeight: FontWeight.w600,
                  color: theme.primaryText,
                ),
              ),
              const SizedBox(height: 16.0),
              Container(
                width: 64.0,
                height: 64.0,
                decoration: BoxDecoration(
                  color: blue.withOpacity(0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hasLocation
                      ? Icons.storefront_outlined
                      : Icons.location_off_outlined,
                  size: 30.0,
                  color: blue,
                ),
              ),
              const SizedBox(height: 14.0),
              Text(
                hasLocation ? 'Nothing nearby yet' : 'Location is off',
                style: GoogleFonts.inter(
                  fontSize: 17.0,
                  fontWeight: FontWeight.w600,
                  color: theme.primaryText,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                hasLocation
                    ? 'Produce from growers near you will show up here.'
                    : 'Turn on location to see produce from growers near you.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 14.0,
                  color: theme.secondaryText,
                ),
              ),
              const SizedBox(height: 14.0),
              TextButton.icon(
                onPressed: onMarketplaceTap,
                icon: const Icon(Icons.storefront_outlined, size: 18.0),
                label: Text(
                  'Browse marketplace',
                  style: GoogleFonts.inter(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: blue,
                  backgroundColor: blue.withOpacity(0.10),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 10.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20.0),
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
