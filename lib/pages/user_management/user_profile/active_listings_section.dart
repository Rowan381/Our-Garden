import 'package:flutter/material.dart';
import '/backend/backend.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/custom_functions.dart' as functions;
import 'package:google_fonts/google_fonts.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import '/auth/firebase_auth/auth_util.dart';

class ActiveListingsSection extends StatelessWidget {
  final dynamic model;
  const ActiveListingsSection({Key? key, required this.model})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 461.0),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 24.0, 16.0, 8.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Same heading style as "Visible Gardens" so the page reads as one
              Text(
                'My Listings',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 20.0,
                  fontWeight: FontWeight.w600,
                  color: theme.primaryText,
                ),
              ),
              const SizedBox(height: 12.0),
              if (model.hasActiveListing == true)
                _ListingsRow()
              else
                _EmptyState(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ListingsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return SizedBox(
      height: 200.0,
      child: StreamBuilder<List<ProductRecord>>(
        stream: queryProductRecord(
          queryBuilder: (productRecord) => productRecord
              .where('seller', isEqualTo: currentUserReference)
              .where('isArchived', isEqualTo: false),
        ),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return Center(
              child: SizedBox(
                width: 32.0,
                height: 32.0,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(theme.primary),
                ),
              ),
            );
          }
          final listings = snapshot.data!;
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            primary: false,
            scrollDirection: Axis.horizontal,
            itemCount: listings.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12.0),
            itemBuilder: (context, i) => _ListingCard(listing: listings[i]),
          );
        },
      ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({required this.listing});
  final ProductRecord listing;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final price =
        functions.displayValidPrice(listing.price ?? 0.0) ?? '0.00';

    return GestureDetector(
      onTap: () => context.pushNamed(
        MyListingWidget.routeName,
        queryParameters: {
          'listingtoPost': serializeParam(
            listing.reference,
            ParamType.DocumentReference,
          ),
        }.withoutNulls,
      ),
      child: Container(
        width: 240.0,
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
          borderRadius: BorderRadius.circular(12.0),
          boxShadow: const [
            BoxShadow(
              blurRadius: 8.0,
              color: Color(0x1A0F1113),
              offset: Offset(0.0, 2.0),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Image.network(
              listing.image == ''
                  ? 'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/plantculture-mltpm2/assets/krb97ghfkdfv/applogostransparent2-24.png'
                  : listing.image,
              height: 128.0,
              fit: BoxFit.cover,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12.0, 10.0, 12.0, 10.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      listing.title ?? 'New Listing',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 15.0,
                        fontWeight: FontWeight.w500,
                        color: theme.primaryText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  Text(
                    '\$$price',
                    style: GoogleFonts.inter(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w600,
                      color: theme.primaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Plain empty state, no box, styled to match "No gardens yet".
class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64.0,
            height: 64.0,
            decoration: BoxDecoration(
              color: theme.secondary.withOpacity(0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.storefront_outlined,
              size: 30.0,
              color: theme.secondary,
            ),
          ),
          const SizedBox(height: 14.0),
          Text(
            'No listings yet',
            style: GoogleFonts.inter(
              fontSize: 17.0,
              fontWeight: FontWeight.w600,
              color: theme.primaryText,
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            'Things you put up on the Marketplace will show up here.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 14.0,
              color: theme.secondaryText,
            ),
          ),
          const SizedBox(height: 14.0),
          TextButton.icon(
            onPressed: () => context.pushNamed(PostListingWidget.routeName),
            icon: const Icon(Icons.add, size: 18.0),
            label: Text(
              'Create listing',
              style: GoogleFonts.inter(
                fontSize: 14.0,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: theme.secondary,
              backgroundColor: theme.secondary.withOpacity(0.10),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20.0),
              ),
            ),
          ),
        ],
      ),
    );
  }
}