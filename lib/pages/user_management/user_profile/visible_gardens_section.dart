import 'dart:async';

import 'package:flutter/material.dart';
import '/backend/backend.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '/auth/firebase_auth/auth_util.dart';

/// Instagram-style grid of the current user's public gardens.
/// - Loading: quiet grey placeholder squares (no spinner)
/// - No gardens (or the query fails): "No gardens yet" message
/// - Broken/missing garden photo: light blue tile with a plant icon
class VisibleGardensSection extends StatefulWidget {
  const VisibleGardensSection({Key? key}) : super(key: key);

  static const double _gap = 3.0;

  @override
  State<VisibleGardensSection> createState() => _VisibleGardensSectionState();
}

class _VisibleGardensSectionState extends State<VisibleGardensSection> {
  static const double _gridWidth = 400.0;
  static const double _gap = VisibleGardensSection._gap;

  late final Stream<List<GardensRecord>> _gardensStream;
  Timer? _timeout;
  bool _gaveUpWaiting = false;

  @override
  void initState() {
    super.initState();
    _gardensStream = queryGardensRecord(
      queryBuilder: (gardensRecord) => gardensRecord
          .where('uid', isEqualTo: currentUserReference?.id)
          .where('public', isEqualTo: true),
    );
    // FlutterFlow's query helper swallows errors, so a failed query never
    // finishes loading. After a few seconds, stop waiting and show the
    // "No gardens yet" message instead of grey boxes forever.
    _timeout = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _gaveUpWaiting = true);
    });
  }

  @override
  void dispose() {
    _timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return Align(
      alignment: AlignmentDirectional(0.0, 2.02),
      child: Container(
        width: 452.0,
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            Align(
              alignment: AlignmentDirectional(0.0, -1.0),
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(16.0, 16.0, 16.0, 0.0),
                child: Text(
                  'Visible Gardens',
                  style: theme.headlineMedium.override(
                        font: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontStyle: theme.headlineMedium.fontStyle,
                        ),
                        fontSize: 22.0,
                        letterSpacing: 0.0,
                        fontWeight: FontWeight.w600,
                        fontStyle: theme.headlineMedium.fontStyle,
                      ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(0.0, 12.0, 0.0, 16.0),
              child: SizedBox(
                width: _gridWidth,
                child: StreamBuilder<List<GardensRecord>>(
                  stream: _gardensStream,
                  builder: (context, snapshot) {
                    // If the query fails (e.g. missing Firestore index or
                    // permissions), show the empty state instead of spinning
                    // forever. The real error is printed in the Terminal.
                    if (snapshot.hasError) {
                      debugPrint(
                          'Visible Gardens query failed: ${snapshot.error}');
                      return const _EmptyGardens();
                    }

                    if (!snapshot.hasData) {
                      return _gaveUpWaiting
                          ? const _EmptyGardens()
                          : const _LoadingGrid();
                    }

                    final gardens = snapshot.data!;
                    if (gardens.isEmpty) {
                      return const _EmptyGardens();
                    }

                    return GridView.builder(
                      padding: EdgeInsets.zero,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: _gap,
                        mainAxisSpacing: _gap,
                        childAspectRatio: 1.0,
                      ),
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      itemCount: gardens.length,
                      itemBuilder: (context, index) =>
                          _GardenTile(garden: gardens[index]),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const Color _brandBlue = Color(0xFF4BA9E3);
const Color _lightBlue = Color(0xFFD1F3FF);
const Color _placeholderGrey = Color(0xFFEFF2F5);

/// One square photo in the grid.
class _GardenTile extends StatelessWidget {
  const _GardenTile({required this.garden});

  final GardensRecord garden;

  @override
  Widget build(BuildContext context) {
    final url = garden.imageurl;

    return InkWell(
      splashColor: Colors.transparent,
      focusColor: Colors.transparent,
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      onTap: () async {
        context.goNamed('viewGarden', queryParameters: {
          'gardenRef': garden.reference,
        });
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2.0),
        child: url.isEmpty
            ? const _NoPhotoTile()
            : Image.network(
                url,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                // Plain grey square while the photo loads (no spinner).
                loadingBuilder: (context, child, progress) => progress == null
                    ? child
                    : Container(color: _placeholderGrey),
                errorBuilder: (context, error, stackTrace) =>
                    const _NoPhotoTile(),
              ),
      ),
    );
  }
}

/// Shown when a garden has no photo or the photo fails to load.
class _NoPhotoTile extends StatelessWidget {
  const _NoPhotoTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _lightBlue,
      child: Center(
        child: Icon(
          Icons.local_florist_outlined,
          color: _brandBlue,
          size: 32.0,
        ),
      ),
    );
  }
}

/// Three quiet grey squares while gardens are loading.
class _LoadingGrid extends StatelessWidget {
  const _LoadingGrid();

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      crossAxisSpacing: VisibleGardensSection._gap,
      mainAxisSpacing: VisibleGardensSection._gap,
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: List.generate(
        3,
        (_) => ClipRRect(
          borderRadius: BorderRadius.circular(2.0),
          child: Container(color: _placeholderGrey),
        ),
      ),
    );
  }
}

/// "No gardens yet" message, Instagram-style.
class _EmptyGardens extends StatelessWidget {
  const _EmptyGardens();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 32.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64.0,
            height: 64.0,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _brandBlue, width: 2.0),
            ),
            child: Icon(
              Icons.grid_on_outlined,
              color: _brandBlue,
              size: 30.0,
            ),
          ),
          SizedBox(height: 12.0),
          Text(
            'No gardens yet',
            style: TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 4.0),
          Text(
            'Gardens you make public will show up here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.0,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }
}