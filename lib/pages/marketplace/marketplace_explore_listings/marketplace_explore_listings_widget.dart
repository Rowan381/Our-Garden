import '/auth/firebase_auth/auth_util.dart';
import '/backend/api_requests/api_calls.dart';
import '/backend/backend.dart';
import '/components/tour_market_widget.dart';
import '/flutter_flow/flutter_flow_animations.dart';
import '/flutter_flow/flutter_flow_button_tabbar.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/pages/marketplace/marketplace_assets/listing/listing_widget.dart';
import '/pages/marketplace/marketplace_assets/listing_large/listing_large_widget.dart';
import '/flutter_flow/custom_functions.dart' as functions;
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'marketplace_explore_listings_model.dart';
export 'marketplace_explore_listings_model.dart';

class MarketplaceExploreListingsWidget extends StatefulWidget {
  const MarketplaceExploreListingsWidget({
    super.key,
    bool? onTour,
  }) : this.onTour = onTour ?? false;

  final bool onTour;

  static String routeName = 'MarketplaceExploreListings';
  static String routePath = '/marketplaceExploreListings';

  @override
  State<MarketplaceExploreListingsWidget> createState() =>
      _MarketplaceExploreListingsWidgetState();
}

class _MarketplaceExploreListingsWidgetState
    extends State<MarketplaceExploreListingsWidget>
    with TickerProviderStateMixin {
  late MarketplaceExploreListingsModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  final animationsMap = <String, AnimationInfo>{};

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => MarketplaceExploreListingsModel());

    // On page load action.
    SchedulerBinding.instance.addPostFrameCallback((_) async {
      try {
        _model.tempNotMine = await queryProductRecordOnce(
          queryBuilder: (productRecord) => productRecord
              .where('isArchived', isEqualTo: false)
              .where('seller', isNotEqualTo: currentUserReference),
          limit: 50,
        );
        _model.tempMine = await queryProductRecordOnce(
          queryBuilder: (productRecord) => productRecord.where(
            'seller',
            isEqualTo: currentUserReference,
          ),
          limit: 50,
        );
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to load listings: ${e.toString()}')),
          );
        }
        _model.tempNotMine = [];
        _model.tempMine = [];
      }
      if (isAndroid) {
        _model.linkToApp =
            'https://play.google.com/store/apps/details?id=com.plantculture';
        safeSetState(() {});
      }
      if (widget.onTour) {
        await showDialog(
          barrierColor: Color(0x32000000),
          context: context,
          builder: (dialogContext) {
            return Dialog(
              elevation: 0,
              insetPadding: EdgeInsets.zero,
              backgroundColor: Colors.transparent,
              alignment: AlignmentDirectional(0.0, 0.0)
                  .resolve(Directionality.of(context)),
              child: GestureDetector(
                onTap: () {
                  FocusScope.of(dialogContext).unfocus();
                  FocusManager.instance.primaryFocus?.unfocus();
                },
                child: TourMarketWidget(),
              ),
            );
          },
        );
      }
      if (!((valueOrDefault(currentUserDocument?.stripeAccountID, '') != '') &&
          !valueOrDefault<bool>(
              currentUserDocument?.stripeChargesEnabled, false))) {
        safeSetState(() {});
        return;
      }
      _model.stripeRetrieveOnLoad =
          await StripeGroup.retrieveAccountInfoCall.call(
        accountID: valueOrDefault(currentUserDocument?.stripeAccountID, ''),
      );

      if ((_model.stripeRetrieveOnLoad?.succeeded ?? true)) {
        if (!StripeGroup.retrieveAccountInfoCall.chargesEnabled(
          (_model.stripeRetrieveOnLoad?.jsonBody ?? ''),
        )!) {
          safeSetState(() {});
          return;
        }

        await currentUserReference!.update(createUsersRecordData(
          stripeChargesEnabled: true,
        ));
      } else {
        safeSetState(() {});
        return;
      }

      safeSetState(() {});
    });

    _model.textController ??= TextEditingController();
    _model.textFieldFocusNode ??= FocusNode();

    _model.tabBarController1 = TabController(
      vsync: this,
      length: 2,
      initialIndex: 0,
    )..addListener(() => safeSetState(() {}));

    _model.tabBarController2 = TabController(
      vsync: this,
      length: 1,
      initialIndex: 0,
    )..addListener(() => safeSetState(() {}));

    animationsMap.addAll({
      'textFieldOnActionTriggerAnimation': AnimationInfo(
        trigger: AnimationTrigger.onActionTrigger,
        applyInitialState: true,
        effectsBuilder: () => [
          ScaleEffect(
            curve: Curves.easeIn,
            delay: 0.0.ms,
            duration: 630.0.ms,
            begin: Offset(1.0, 1.0),
            end: Offset(1.0, 1.0),
          ),
        ],
      ),
    });
    setupAnimations(
      animationsMap.values.where((anim) =>
          anim.trigger == AnimationTrigger.onActionTrigger ||
          !anim.applyInitialState),
      this,
    );
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  Future<void> _onSellPressed() async {
    var _shouldSetState =
        false;
    if (valueOrDefault(
                currentUserDocument
                    ?.stripeAccountID,
                '') ==
            '') {
      await currentUserReference!
          .update(
              createUsersRecordData(
        stripeAccountID: '',
      ));
    }
    if (valueOrDefault<
                bool>(
            currentUserDocument
                ?.stripeChargesEnabled,
            false) &&
        (valueOrDefault(
                    currentUserDocument
                        ?.stripeAccountID,
                    '') !=
                '')) {
    } else if (valueOrDefault(
                currentUserDocument
                    ?.stripeAccountID,
                '') !=
            '') {
      var confirmDialogResponse =
          await showDialog<
                  bool>(
                context:
                    context,
                builder:
                    (alertDialogContext) {
                  return AlertDialog(
                    title: Text(
                        'Set up Your Stripe Account'),
                    content:
                        Text('Please finish setting up your Stripe account to sell'),
                    actions: [
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(alertDialogContext, false),
                        child:
                            Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(alertDialogContext, true),
                        child:
                            Text('Proceed'),
                      ),
                    ],
                  );
                },
              ) ??
              false;
      if (!confirmDialogResponse) {
        if (_shouldSetState)
          safeSetState(
              () {});
        return;
      }
      _model.stripeRetrieveAccountInfo =
          await StripeGroup
              .retrieveAccountInfoCall
              .call(
        accountID: valueOrDefault(
            currentUserDocument
                ?.stripeAccountID,
            ''),
      );

      _shouldSetState =
          true;
      if (!(_model
              .stripeRetrieveAccountInfo
              ?.succeeded ??
          true)) {
        if (_shouldSetState)
          safeSetState(
              () {});
        return;
      }
      if (StripeGroup
          .retrieveAccountInfoCall
          .chargesEnabled(
        (_model.stripeRetrieveAccountInfo
                ?.jsonBody ??
            ''),
      )!) {
        await currentUserReference!
            .update(
                createUsersRecordData(
          stripeChargesEnabled:
              true,
        ));
      } else {
        _model.stripeCreateAccountLink2 =
            await StripeGroup
                .createAccountLinkCall
                .call(
          account: valueOrDefault(
              currentUserDocument
                  ?.stripeAccountID,
              ''),
          type:
              'account_onboarding',
          refreshUrl: _model
              .linkToApp,
          returnUrl: _model
              .linkToApp,
        );

        _shouldSetState =
            true;
        if ((_model
                .stripeCreateAccountLink2
                ?.succeeded ??
            true)) {
          await launchURL(
              StripeGroup
                  .createAccountLinkCall
                  .url(
            (_model.stripeCreateAccountLink2
                    ?.jsonBody ??
                ''),
          )!);
        } else {
          if (_shouldSetState)
            safeSetState(
                () {});
          return;
        }

        _model.stripeRetrieveAccountInfo2 =
            await StripeGroup
                .retrieveAccountInfoCall
                .call(
          accountID: valueOrDefault(
              currentUserDocument
                  ?.stripeAccountID,
              ''),
        );

        _shouldSetState =
            true;
        if ((_model
                .stripeRetrieveAccountInfo2
                ?.succeeded ??
            true)) {
          if (StripeGroup
              .retrieveAccountInfoCall
              .chargesEnabled(
            (_model.stripeRetrieveAccountInfo2
                    ?.jsonBody ??
                ''),
          )!) {
            await currentUserReference!
                .update(
                    createUsersRecordData(
              stripeChargesEnabled:
                  true,
            ));
          } else {
            if (_shouldSetState)
              safeSetState(
                  () {});
            return;
          }
        } else {
          if (_shouldSetState)
            safeSetState(
                () {});
          return;
        }
      }
    } else {
      var confirmDialogResponse =
          await showDialog<
                  bool>(
                context:
                    context,
                builder:
                    (alertDialogContext) {
                  return AlertDialog(
                    title: Text(
                        'Set up Your Stripe Account'),
                    content:
                        Text('Please set up a Stripe account to sell your produce'),
                    actions: [
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(alertDialogContext, false),
                        child:
                            Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(alertDialogContext, true),
                        child:
                            Text('Proceed'),
                      ),
                    ],
                  );
                },
              ) ??
              false;
      if (!confirmDialogResponse) {
        if (_shouldSetState)
          safeSetState(
              () {});
        return;
      }
      _model.createStripeAccount =
          await StripeGroup
              .accountsCall
              .call(
        businessType:
            'individual',
        type: 'standard',
        country: 'us',
        email:
            currentUserEmail,
      );

      _shouldSetState =
          true;
      if ((_model
              .createStripeAccount
              ?.succeeded ??
          true)) {
        await currentUserReference!
            .update(
                createUsersRecordData(
          stripeAccountID:
              StripeGroup
                  .accountsCall
                  .id(
            (_model.createStripeAccount
                    ?.jsonBody ??
                ''),
          ),
        ));
        _model.stripeCreateAccountLink =
            await StripeGroup
                .createAccountLinkCall
                .call(
          account: StripeGroup
              .accountsCall
              .id(
            (_model.createStripeAccount
                    ?.jsonBody ??
                ''),
          ),
          type:
              'account_onboarding',
          refreshUrl: _model
              .linkToApp,
          returnUrl: _model
              .linkToApp,
        );

        _shouldSetState =
            true;
        if ((_model
                .stripeCreateAccountLink
                ?.succeeded ??
            true)) {
          await currentUserReference!
              .update(
                  createUsersRecordData(
            stripeAccountSetup:
                StripeGroup
                    .createAccountLinkCall
                    .url(
              (_model.stripeCreateAccountLink
                      ?.jsonBody ??
                  ''),
            ),
          ));
          await launchURL(
              StripeGroup
                  .createAccountLinkCall
                  .url(
            (_model.stripeCreateAccountLink
                    ?.jsonBody ??
                ''),
          )!);
        } else {
          if (_shouldSetState)
            safeSetState(
                () {});
          return;
        }
      } else {
        if (_shouldSetState)
          safeSetState(
              () {});
        return;
      }

      _model.stripeRetrieveAccountInfo3 =
          await StripeGroup
              .retrieveAccountInfoCall
              .call(
        accountID: valueOrDefault(
            currentUserDocument
                ?.stripeAccountID,
            ''),
      );

      _shouldSetState =
          true;
      if ((_model
              .stripeRetrieveAccountInfo3
              ?.succeeded ??
          true)) {
        if (StripeGroup
            .retrieveAccountInfoCall
            .chargesEnabled(
          (_model.stripeRetrieveAccountInfo3
                  ?.jsonBody ??
              ''),
        )!) {
          await currentUserReference!
              .update(
                  createUsersRecordData(
            stripeChargesEnabled:
                true,
          ));
        } else {
          if (_shouldSetState)
            safeSetState(
                () {});
          return;
        }
      } else {
        if (_shouldSetState)
          safeSetState(
              () {});
        return;
      }
    }

    if (_model
            .tabBarCurrentIndex1 ==
        0) {
      safeSetState(() {
        _model
            .tabBarController1!
            .animateTo(
          1,
          duration: Duration(
              milliseconds:
                  300),
          curve:
              Curves.ease,
        );
      });

      context.pushNamed(
          PostListingWidget
              .routeName);
    } else {
      context.pushNamed(
          PostListingWidget
              .routeName);
    }

    if (_shouldSetState)
      safeSetState(() {});
  }

  // ---------------------------------------------------------------------------
  // Restyled header (matches Home / Profile: Inter, no outlines, soft blue)
  // ---------------------------------------------------------------------------

  void _toggleLayout() {
    _model.formatSplit = !_model.formatSplit;
    safeSetState(() {});
  }

  Future<void> _onLocationTap() async {
    if (currentUserDocument?.location == null) {
      final ok = await showDialog<bool>(
            context: context,
            builder: (alertDialogContext) => AlertDialog(
              title: Text('Location Services'),
              content: Text(
                  'In order to search nearby, this app requires access to your current location.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(alertDialogContext, false),
                  child: Text('Not Now'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(alertDialogContext, true),
                  child: Text('Confirm'),
                ),
              ],
            ),
          ) ??
          false;
      if (!ok) return;
    }
    context.pushNamed(LocationServicesWidget.routeName);
  }

  Widget _headerIcon(IconData icon, String tooltip, VoidCallback onTap) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 24.0,
          color: FlutterFlowTheme.of(context).primaryText),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final blue = theme.secondary;
    final onMine = _model.tabBarCurrentIndex1 == 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 8.0, 8.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1: title + actions
          Row(
            children: [
              Expanded(
                child: Text(
                  'OurMarket',
                  style: GoogleFonts.inter(
                    fontSize: 24.0,
                    fontWeight: FontWeight.w700,
                    color: theme.primaryText,
                  ),
                ),
              ),
              if (!onMine)
                _headerIcon(Icons.search_rounded, 'Search', () {
                  context.pushNamed(SearchListingsWidget.routeName);
                }),
              if (!onMine)
                _headerIcon(Icons.shopping_basket_outlined, 'Basket', () {
                  context.pushNamed(BasketPageWidget.routeName);
                }),
              if (onMine &&
                  valueOrDefault<bool>(
                      currentUserDocument?.stripeChargesEnabled, false))
                AuthUserStreamWidget(
                  builder: (context) =>
                      _headerIcon(Icons.receipt_long_outlined, 'Orders', () {
                    context.pushNamed(SellerOrdersPageWidget.routeName);
                  }),
                ),
              const SizedBox(width: 4.0),
              TextButton.icon(
                onPressed: _onSellPressed,
                icon: const Icon(Icons.add, size: 18.0),
                label: Text(
                  'Sell',
                  style: GoogleFonts.inter(
                      fontSize: 14.0, fontWeight: FontWeight.w600),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: blue,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14.0, vertical: 10.0),
                  shape: const StadiumBorder(),
                ),
              ),
              const SizedBox(width: 8.0),
            ],
          ),
          const SizedBox(height: 12.0),

          // Row 2: location chip (Community) or search box (My Listings),
          // plus the grid/list toggle
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Row(
              children: [
                if (onMine)
                  Expanded(
                    child: TextFormField(
                      controller: _model.textController,
                      focusNode: _model.textFieldFocusNode,
                      onChanged: (_) => safeSetState(() {}),
                      cursorColor: blue,
                      style: GoogleFonts.inter(
                          fontSize: 14.0, color: theme.primaryText),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Search your listings',
                        hintStyle: GoogleFonts.inter(
                            fontSize: 14.0, color: theme.secondaryText),
                        filled: true,
                        fillColor: blue.withOpacity(0.08),
                        prefixIcon: Icon(Icons.search_rounded,
                            color: blue, size: 20.0),
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 10.0),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20.0),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20.0),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20.0),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: InkWell(
                      onTap: _onLocationTap,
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
                              currentUserDocument?.location == null
                                  ? Icons.location_off_outlined
                                  : Icons.location_on_outlined,
                              size: 18.0,
                              color: blue,
                            ),
                            const SizedBox(width: 6.0),
                            Flexible(
                              child: AuthUserStreamWidget(
                                builder: (context) {
                                  final city = valueOrDefault(
                                      currentUserDocument?.city, '');
                                  final label =
                                      currentUserDocument?.location == null ||
                                              city == '' ||
                                              city == 'N/A'
                                          ? 'Set your location'
                                          : city;
                                  return Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 14.0,
                                      fontWeight: FontWeight.w600,
                                      color: blue,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (!onMine) const Spacer(),
                const SizedBox(width: 8.0),
                _headerIcon(
                  _model.formatSplit
                      ? Icons.view_agenda_outlined
                      : Icons.grid_view_rounded,
                  _model.formatSplit ? 'List view' : 'Grid view',
                  _toggleLayout,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12.0),

          // Row 3: Community | My Listings toggle
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: _buildTabs(context),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final blue = theme.secondary;

    Widget segment(String label, int index) {
      final selected = _model.tabBarCurrentIndex1 == index;
      return Expanded(
        child: GestureDetector(
          onTap: () => _model.tabBarController1!.animateTo(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color:
                  selected ? theme.secondaryBackground : Colors.transparent,
              borderRadius: BorderRadius.circular(10.0),
              boxShadow: selected
                  ? const [
                      BoxShadow(
                        blurRadius: 4.0,
                        color: Color(0x14000000),
                        offset: Offset(0.0, 1.0),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 14.0,
                fontWeight: FontWeight.w600,
                color: selected ? theme.primaryText : theme.secondaryText,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: blue.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14.0),
      ),
      child: Row(
        children: [
          segment('Community', 0),
          segment('My Listings', 1),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) => GestureDetector(
        onTap: () {
          FocusScope.of(context).unfocus();
          FocusManager.instance.primaryFocus?.unfocus();
        },
        child: WillPopScope(
          onWillPop: () async => false,
          child: Scaffold(
            key: scaffoldKey,
            backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
            body: SafeArea(
              top: true,
              child: Builder(
                builder: (context) {
                  if (currentUserEmail != '') {
                    return Column(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        _buildHeader(context),
                        Expanded(
                          child: Column(
                            children: [
                              Expanded(
                                child: TabBarView(
                                  controller: _model.tabBarController1,
                                  children: [
                                    Builder(
                                      builder: (context) {
                                        if ((currentUserDocument?.location !=
                                                null) &&
                                            (valueOrDefault(
                                                    currentUserDocument?.city,
                                                    '') !=
                                                'N/A')) {
                                          return Builder(
                                            builder: (context) {
                                              if (_model.formatSplit) {
                                                return Padding(
                                                  padding: EdgeInsetsDirectional
                                                      .fromSTEB(
                                                          0.0, 10.0, 0.0, 0.0),
                                                  child: Builder(
                                                    builder: (context) {
                                                      final gridView = functions
                                                              .getProductsDistance(
                                                                  _model
                                                                      .tempNotMine
                                                                      ?.toList(),
                                                                  1000.0,
                                                                  currentUserDocument
                                                                      ?.location)
                                                              ?.toList() ??
                                                          [];
                                                      if (gridView.isEmpty) {
                                                        return _MarketEmptyState(
                                                          message1:
                                                              'Nothing for sale nearby',
                                                          message2:
                                                              'Check back soon, new produce gets listed all the time.',
                                                        );
                                                      }

                                                      return GridView.builder(
                                                        padding:
                                                            EdgeInsets.zero,
                                                        gridDelegate:
                                                            SliverGridDelegateWithFixedCrossAxisCount(
                                                          crossAxisCount: 2,
                                                          crossAxisSpacing: 5.0,
                                                          childAspectRatio: 1.0,
                                                        ),
                                                        scrollDirection:
                                                            Axis.vertical,
                                                        itemCount:
                                                            gridView.length,
                                                        itemBuilder: (context,
                                                            gridViewIndex) {
                                                          final gridViewItem =
                                                              gridView[
                                                                  gridViewIndex];
                                                          return InkWell(
                                                            splashColor: Colors
                                                                .transparent,
                                                            focusColor: Colors
                                                                .transparent,
                                                            hoverColor: Colors
                                                                .transparent,
                                                            highlightColor:
                                                                Colors
                                                                    .transparent,
                                                            onTap: () async {
                                                              if (gridViewItem
                                                                      .seller ==
                                                                  currentUserReference) {
                                                                context
                                                                    .pushNamed(
                                                                  MyListingWidget
                                                                      .routeName,
                                                                  queryParameters:
                                                                      {
                                                                    'listingtoPost':
                                                                        serializeParam(
                                                                      gridViewItem
                                                                          .reference,
                                                                      ParamType
                                                                          .DocumentReference,
                                                                    ),
                                                                  }.withoutNulls,
                                                                );
                                                              } else {
                                                                context
                                                                    .pushNamed(
                                                                  ListingDetailsWidget
                                                                      .routeName,
                                                                  queryParameters:
                                                                      {
                                                                    'listingtoPost':
                                                                        serializeParam(
                                                                      gridViewItem
                                                                          .reference,
                                                                      ParamType
                                                                          .DocumentReference,
                                                                    ),
                                                                  }.withoutNulls,
                                                                );
                                                              }
                                                            },
                                                            child:
                                                                wrapWithModel(
                                                              model: _model
                                                                  .listingModels1
                                                                  .getModel(
                                                                currentUserUid,
                                                                gridViewIndex,
                                                              ),
                                                              updateCallback: () =>
                                                                  safeSetState(
                                                                      () {}),
                                                              child:
                                                                  ListingWidget(
                                                                key: Key(
                                                                  'Keyk33_${currentUserUid}',
                                                                ),
                                                                listingPrice:
                                                                    valueOrDefault<
                                                                        String>(
                                                                  functions.displayValidPrice(
                                                                      gridViewItem
                                                                          .price),
                                                                  '0.00',
                                                                ),
                                                                listingName:
                                                                    valueOrDefault<
                                                                        String>(
                                                                  gridViewItem
                                                                      .title,
                                                                  'New Listing',
                                                                ),
                                                                listingImage:
                                                                    valueOrDefault<
                                                                        String>(
                                                                  gridViewItem
                                                                      .image,
                                                                  'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/plantculture-mltpm2/assets/krb97ghfkdfv/applogostransparent2-24.png',
                                                                ),
                                                                listingUnit:
                                                                    valueOrDefault<
                                                                        String>(
                                                                  gridViewItem
                                                                      .unitType,
                                                                  'pound',
                                                                ),
                                                                numUnits:
                                                                    valueOrDefault<
                                                                        int>(
                                                                  gridViewItem
                                                                      .units,
                                                                  0,
                                                                ),
                                                                listing:
                                                                    gridViewItem,
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      );
                                                    },
                                                  ),
                                                );
                                              } else {
                                                return Padding(
                                                  padding: EdgeInsetsDirectional
                                                      .fromSTEB(
                                                          0.0, 10.0, 0.0, 0.0),
                                                  child: Builder(
                                                    builder: (context) {
                                                      final listView = functions
                                                              .getProductsDistance(
                                                                  _model
                                                                      .tempNotMine
                                                                      ?.toList(),
                                                                  1000.0,
                                                                  currentUserDocument
                                                                      ?.location)
                                                              ?.toList() ??
                                                          [];
                                                      if (listView.isEmpty) {
                                                        return _MarketEmptyState(
                                                          message1:
                                                              'Nothing for sale nearby',
                                                          message2:
                                                              'Check back soon, new produce gets listed all the time.',
                                                        );
                                                      }

                                                      return ListView.builder(
                                                        padding:
                                                            EdgeInsets.zero,
                                                        shrinkWrap: true,
                                                        scrollDirection:
                                                            Axis.vertical,
                                                        itemCount:
                                                            listView.length,
                                                        itemBuilder: (context,
                                                            listViewIndex) {
                                                          final listViewItem =
                                                              listView[
                                                                  listViewIndex];
                                                          return InkWell(
                                                            splashColor: Colors
                                                                .transparent,
                                                            focusColor: Colors
                                                                .transparent,
                                                            hoverColor: Colors
                                                                .transparent,
                                                            highlightColor:
                                                                Colors
                                                                    .transparent,
                                                            onTap: () async {
                                                              context.pushNamed(
                                                                ListingDetailsWidget
                                                                    .routeName,
                                                                queryParameters:
                                                                    {
                                                                  'listingtoPost':
                                                                      serializeParam(
                                                                    listViewItem
                                                                        .reference,
                                                                    ParamType
                                                                        .DocumentReference,
                                                                  ),
                                                                }.withoutNulls,
                                                              );
                                                            },
                                                            child:
                                                                wrapWithModel(
                                                              model: _model
                                                                  .listingLargeModels1
                                                                  .getModel(
                                                                currentUserUid,
                                                                listViewIndex,
                                                              ),
                                                              updateCallback: () =>
                                                                  safeSetState(
                                                                      () {}),
                                                              child:
                                                                  ListingLargeWidget(
                                                                key: Key(
                                                                  'Keywb2_${currentUserUid}',
                                                                ),
                                                                listingPrice: functions
                                                                    .displayValidPrice(
                                                                        listViewItem
                                                                            .price)!,
                                                                listingName:
                                                                    listViewItem
                                                                        .title,
                                                                listingImage:
                                                                    listViewItem
                                                                        .image,
                                                                listingUnit:
                                                                    listViewItem
                                                                        .unitType,
                                                                numUnits:
                                                                    listViewItem
                                                                        .units,
                                                                listing:
                                                                    listViewItem,
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      );
                                                    },
                                                  ),
                                                );
                                              }
                                            },
                                          );
                                        } else if (_model
                                            .enoughListingsToFilterByLoc) {
                                          return Padding(
                                            padding:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    5.0, 10.0, 5.0, 0.0),
                                            child: Builder(
                                              builder: (context) {
                                                final grid = _model.tempNotMine
                                                        ?.where((e) =>
                                                            (e.seller !=
                                                                currentUserReference) &&
                                                            (e.isArchived ==
                                                                false))
                                                        .toList()
                                                        .toList() ??
                                                    [];
                                                if (grid.isEmpty) {
                                                  return Center(
                                                    child:
                                                        _MarketEmptyState(
                                                      message1:
                                                          'Nothing for sale yet',
                                                      message2:
                                                          'Check back soon, new produce gets listed all the time.',
                                                    ),
                                                  );
                                                }

                                                return GridView.builder(
                                                  padding: EdgeInsets.zero,
                                                  gridDelegate:
                                                      SliverGridDelegateWithFixedCrossAxisCount(
                                                    crossAxisCount: 2,
                                                    crossAxisSpacing: 5.0,
                                                    childAspectRatio: 1.0,
                                                  ),
                                                  scrollDirection:
                                                      Axis.vertical,
                                                  itemCount: grid.length,
                                                  itemBuilder:
                                                      (context, gridIndex) {
                                                    final gridItem =
                                                        grid[gridIndex];
                                                    return Visibility(
                                                      visible: gridItem
                                                              .seller !=
                                                          currentUserReference,
                                                      child: InkWell(
                                                        splashColor:
                                                            Colors.transparent,
                                                        focusColor:
                                                            Colors.transparent,
                                                        hoverColor:
                                                            Colors.transparent,
                                                        highlightColor:
                                                            Colors.transparent,
                                                        onTap: () async {
                                                          if (gridItem.seller ==
                                                              currentUserReference) {
                                                            context.pushNamed(
                                                              MyListingWidget
                                                                  .routeName,
                                                              queryParameters: {
                                                                'listingtoPost':
                                                                    serializeParam(
                                                                  gridItem
                                                                      .reference,
                                                                  ParamType
                                                                      .DocumentReference,
                                                                ),
                                                              }.withoutNulls,
                                                            );
                                                          } else {
                                                            context.pushNamed(
                                                              ListingDetailsWidget
                                                                  .routeName,
                                                              queryParameters: {
                                                                'listingtoPost':
                                                                    serializeParam(
                                                                  gridItem
                                                                      .reference,
                                                                  ParamType
                                                                      .DocumentReference,
                                                                ),
                                                              }.withoutNulls,
                                                            );
                                                          }
                                                        },
                                                        child: wrapWithModel(
                                                          model: _model
                                                              .listingModels2
                                                              .getModel(
                                                            currentUserUid,
                                                            gridIndex,
                                                          ),
                                                          updateCallback: () =>
                                                              safeSetState(
                                                                  () {}),
                                                          child: ListingWidget(
                                                            key: Key(
                                                              'Keyxik_${currentUserUid}',
                                                            ),
                                                            listingPrice: functions
                                                                .displayValidPrice(
                                                                    gridItem
                                                                        .price)!,
                                                            listingName:
                                                                gridItem.title,
                                                            listingImage:
                                                                gridItem.image,
                                                            listingUnit:
                                                                gridItem
                                                                    .unitType,
                                                            numUnits:
                                                                gridItem.units,
                                                            listing: gridItem,
                                                          ),
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                );
                                              },
                                            ),
                                          );
                                        } else {
                                          return Builder(
                                            builder: (context) {
                                              if (_model.formatSplit) {
                                                return Padding(
                                                  padding: EdgeInsetsDirectional
                                                      .fromSTEB(
                                                          5.0, 10.0, 5.0, 0.0),
                                                  child: Builder(
                                                    builder: (context) {
                                                      final grid2 = _model
                                                              .tempNotMine
                                                              ?.toList() ??
                                                          [];
                                                      if (grid2.isEmpty) {
                                                        return Center(
                                                          child:
                                                              _MarketEmptyState(
                                                            message1:
                                                                'Nothing for sale yet',
                                                            message2:
                                                                'Check back soon, new produce gets listed all the time.',
                                                          ),
                                                        );
                                                      }

                                                      return GridView.builder(
                                                        padding:
                                                            EdgeInsets.zero,
                                                        gridDelegate:
                                                            SliverGridDelegateWithFixedCrossAxisCount(
                                                          crossAxisCount: 2,
                                                          crossAxisSpacing: 5.0,
                                                          childAspectRatio: 1.0,
                                                        ),
                                                        scrollDirection:
                                                            Axis.vertical,
                                                        itemCount: grid2.length,
                                                        itemBuilder: (context,
                                                            grid2Index) {
                                                          final grid2Item =
                                                              grid2[grid2Index];
                                                          return InkWell(
                                                            splashColor: Colors
                                                                .transparent,
                                                            focusColor: Colors
                                                                .transparent,
                                                            hoverColor: Colors
                                                                .transparent,
                                                            highlightColor:
                                                                Colors
                                                                    .transparent,
                                                            onTap: () async {
                                                              if (grid2Item
                                                                      .seller ==
                                                                  currentUserReference) {
                                                                context
                                                                    .pushNamed(
                                                                  MyListingWidget
                                                                      .routeName,
                                                                  queryParameters:
                                                                      {
                                                                    'listingtoPost':
                                                                        serializeParam(
                                                                      grid2Item
                                                                          .reference,
                                                                      ParamType
                                                                          .DocumentReference,
                                                                    ),
                                                                  }.withoutNulls,
                                                                );
                                                              } else {
                                                                context
                                                                    .pushNamed(
                                                                  ListingDetailsWidget
                                                                      .routeName,
                                                                  queryParameters:
                                                                      {
                                                                    'listingtoPost':
                                                                        serializeParam(
                                                                      grid2Item
                                                                          .reference,
                                                                      ParamType
                                                                          .DocumentReference,
                                                                    ),
                                                                  }.withoutNulls,
                                                                );
                                                              }
                                                            },
                                                            child:
                                                                wrapWithModel(
                                                              model: _model
                                                                  .listingModels3
                                                                  .getModel(
                                                                currentUserUid,
                                                                grid2Index,
                                                              ),
                                                              updateCallback: () =>
                                                                  safeSetState(
                                                                      () {}),
                                                              child:
                                                                  ListingWidget(
                                                                key: Key(
                                                                  'Keyphm_${currentUserUid}',
                                                                ),
                                                                listingPrice: functions
                                                                    .displayValidPrice(
                                                                        grid2Item
                                                                            .price)!,
                                                                listingName:
                                                                    grid2Item
                                                                        .title,
                                                                listingImage:
                                                                    grid2Item
                                                                        .image,
                                                                listingUnit:
                                                                    grid2Item
                                                                        .unitType,
                                                                numUnits:
                                                                    grid2Item
                                                                        .units,
                                                                listing:
                                                                    grid2Item,
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      );
                                                    },
                                                  ),
                                                );
                                              } else {
                                                return Padding(
                                                  padding: EdgeInsetsDirectional
                                                      .fromSTEB(
                                                          5.0, 10.0, 5.0, 0.0),
                                                  child: Builder(
                                                    builder: (context) {
                                                      final listView1 = _model
                                                              .tempNotMine
                                                              ?.toList() ??
                                                          [];
                                                      if (listView1.isEmpty) {
                                                        return Center(
                                                          child:
                                                              _MarketEmptyState(
                                                            message1:
                                                                'Nothing for sale yet',
                                                            message2:
                                                                'Check back soon, new produce gets listed all the time.',
                                                          ),
                                                        );
                                                      }

                                                      return ListView.builder(
                                                        padding:
                                                            EdgeInsets.zero,
                                                        shrinkWrap: true,
                                                        scrollDirection:
                                                            Axis.vertical,
                                                        itemCount:
                                                            listView1.length,
                                                        itemBuilder: (context,
                                                            listView1Index) {
                                                          final listView1Item =
                                                              listView1[
                                                                  listView1Index];
                                                          return InkWell(
                                                            splashColor: Colors
                                                                .transparent,
                                                            focusColor: Colors
                                                                .transparent,
                                                            hoverColor: Colors
                                                                .transparent,
                                                            highlightColor:
                                                                Colors
                                                                    .transparent,
                                                            onTap: () async {
                                                              context.pushNamed(
                                                                ListingDetailsWidget
                                                                    .routeName,
                                                                queryParameters:
                                                                    {
                                                                  'listingtoPost':
                                                                      serializeParam(
                                                                    listView1Item
                                                                        .reference,
                                                                    ParamType
                                                                        .DocumentReference,
                                                                  ),
                                                                }.withoutNulls,
                                                              );
                                                            },
                                                            child:
                                                                wrapWithModel(
                                                              model: _model
                                                                  .listingLargeModels2
                                                                  .getModel(
                                                                currentUserUid,
                                                                listView1Index,
                                                              ),
                                                              updateCallback: () =>
                                                                  safeSetState(
                                                                      () {}),
                                                              child:
                                                                  ListingLargeWidget(
                                                                key: Key(
                                                                  'Keycwq_${currentUserUid}',
                                                                ),
                                                                listingPrice: functions
                                                                    .displayValidPrice(
                                                                        listView1Item
                                                                            .price)!,
                                                                listingName:
                                                                    listView1Item
                                                                        .title,
                                                                listingImage:
                                                                    listView1Item
                                                                        .image,
                                                                listingUnit:
                                                                    listView1Item
                                                                        .unitType,
                                                                numUnits:
                                                                    listView1Item
                                                                        .units,
                                                                listing:
                                                                    listView1Item,
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      );
                                                    },
                                                  ),
                                                );
                                              }
                                            },
                                          );
                                        }
                                      },
                                    ),
                                    Builder(
                                      builder: (context) {
                                        if (_model.formatSplit) {
                                          return Padding(
                                            padding:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    0.0, 5.0, 0.0, 0.0),
                                            child: Builder(
                                              builder: (context) {
                                                final grid3 =
                                                    _model.tempMine?.toList() ??
                                                        [];
                                                if (grid3.isEmpty) {
                                                  return Center(
                                                    child:
                                                        _MarketEmptyState(
                                                      message1:
                                                          'No listings yet',
                                                      message2:
                                                          'Tap Sell to list your first item.',
                                                    ),
                                                  );
                                                }

                                                return GridView.builder(
                                                  padding: EdgeInsets.zero,
                                                  gridDelegate:
                                                      SliverGridDelegateWithFixedCrossAxisCount(
                                                    crossAxisCount: 2,
                                                    crossAxisSpacing: 5.0,
                                                    childAspectRatio: 1.0,
                                                  ),
                                                  scrollDirection:
                                                      Axis.vertical,
                                                  itemCount: grid3.length,
                                                  itemBuilder:
                                                      (context, grid3Index) {
                                                    final grid3Item =
                                                        grid3[grid3Index];
                                                    return Visibility(
                                                      visible: functions
                                                              .easyTextSearch(
                                                                  _model
                                                                      .textController
                                                                      .text,
                                                                  grid3Item
                                                                      .title) ??
                                                          true,
                                                      child: InkWell(
                                                        splashColor:
                                                            Colors.transparent,
                                                        focusColor:
                                                            Colors.transparent,
                                                        hoverColor:
                                                            Colors.transparent,
                                                        highlightColor:
                                                            Colors.transparent,
                                                        onTap: () async {
                                                          context.pushNamed(
                                                            MyListingWidget
                                                                .routeName,
                                                            queryParameters: {
                                                              'listingtoPost':
                                                                  serializeParam(
                                                                grid3Item
                                                                    .reference,
                                                                ParamType
                                                                    .DocumentReference,
                                                              ),
                                                            }.withoutNulls,
                                                          );
                                                        },
                                                        child: wrapWithModel(
                                                          model: _model
                                                              .listingModels4
                                                              .getModel(
                                                            currentUserUid,
                                                            grid3Index,
                                                          ),
                                                          updateCallback: () =>
                                                              safeSetState(
                                                                  () {}),
                                                          child: ListingWidget(
                                                            key: Key(
                                                              'Keylqr_${currentUserUid}',
                                                            ),
                                                            listingPrice:
                                                                valueOrDefault<
                                                                    String>(
                                                              functions
                                                                  .displayValidPrice(
                                                                      grid3Item
                                                                          .price),
                                                              '0.00',
                                                            ),
                                                            listingName:
                                                                grid3Item.title,
                                                            listingImage:
                                                                grid3Item.image,
                                                            listingUnit:
                                                                grid3Item
                                                                    .unitType,
                                                            numUnits:
                                                                grid3Item.units,
                                                            listing: grid3Item,
                                                          ),
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                );
                                              },
                                            ),
                                          );
                                        } else {
                                          return Padding(
                                            padding:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    0.0, 5.0, 0.0, 0.0),
                                            child: Builder(
                                              builder: (context) {
                                                final listView2 =
                                                    _model.tempMine?.toList() ??
                                                        [];

                                                return ListView.separated(
                                                  padding: EdgeInsets.zero,
                                                  shrinkWrap: true,
                                                  scrollDirection:
                                                      Axis.vertical,
                                                  itemCount: listView2.length,
                                                  separatorBuilder: (_, __) =>
                                                      SizedBox(height: 12.0),
                                                  itemBuilder: (context,
                                                      listView2Index) {
                                                    final listView2Item =
                                                        listView2[
                                                            listView2Index];
                                                    return Visibility(
                                                      visible: functions
                                                              .easyTextSearch(
                                                                  _model
                                                                      .textController
                                                                      .text,
                                                                  listView2Item
                                                                      .title) ??
                                                          true,
                                                      child: InkWell(
                                                        splashColor:
                                                            Colors.transparent,
                                                        focusColor:
                                                            Colors.transparent,
                                                        hoverColor:
                                                            Colors.transparent,
                                                        highlightColor:
                                                            Colors.transparent,
                                                        onTap: () async {
                                                          context.pushNamed(
                                                            MyListingWidget
                                                                .routeName,
                                                            queryParameters: {
                                                              'listingtoPost':
                                                                  serializeParam(
                                                                listView2Item
                                                                    .reference,
                                                                ParamType
                                                                    .DocumentReference,
                                                              ),
                                                            }.withoutNulls,
                                                          );
                                                        },
                                                        child: wrapWithModel(
                                                          model: _model
                                                              .listingLargeModels3
                                                              .getModel(
                                                            currentUserUid,
                                                            listView2Index,
                                                          ),
                                                          updateCallback: () =>
                                                              safeSetState(
                                                                  () {}),
                                                          child:
                                                              ListingLargeWidget(
                                                            key: Key(
                                                              'Keyjpz_${currentUserUid}',
                                                            ),
                                                            listingPrice: functions
                                                                .displayValidPrice(
                                                                    listView2Item
                                                                        .price)!,
                                                            listingName:
                                                                listView2Item
                                                                    .title,
                                                            listingImage:
                                                                listView2Item
                                                                    .image,
                                                            listingUnit:
                                                                listView2Item
                                                                    .unitType,
                                                            numUnits:
                                                                listView2Item
                                                                    .units,
                                                            listing:
                                                                listView2Item,
                                                          ),
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                );
                                              },
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  } else {
                    return Column(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        Material(
                          color: Colors.transparent,
                          elevation: 3.0,
                          child: Container(
                            width: MediaQuery.sizeOf(context).width * 1.0,
                            height: 120.0,
                            decoration: BoxDecoration(
                              color: FlutterFlowTheme.of(context)
                                  .secondaryBackground,
                            ),
                            child: Padding(
                              padding: EdgeInsetsDirectional.fromSTEB(
                                  0.0, 1.0, 0.0, 0.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.max,
                                children: [
                                  Align(
                                    alignment: AlignmentDirectional(0.0, -1.0),
                                    child: Padding(
                                      padding: EdgeInsetsDirectional.fromSTEB(
                                          0.0, 13.0, 0.0, 0.0),
                                      child: Text(
                                        'Marketplace',
                                        style: FlutterFlowTheme.of(context)
                                            .bodyMedium
                                            .override(
                                              font: GoogleFonts.inter(
                                                fontWeight:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontWeight,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                              ),
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .primaryText,
                                              fontSize: 32.0,
                                              letterSpacing: 0.0,
                                              fontWeight:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .fontWeight,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .fontStyle,
                                            ),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 382.0,
                                    height: 62.0,
                                    decoration: BoxDecoration(),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.max,
                                      children: [
                                        Builder(
                                          builder: (context) {
                                            if (currentUserDocument?.location ==
                                                null) {
                                              return Padding(
                                                padding: EdgeInsetsDirectional
                                                    .fromSTEB(
                                                        10.0, 0.0, 180.0, 0.0),
                                                child: FlutterFlowIconButton(
                                                  borderColor:
                                                      Colors.transparent,
                                                  borderRadius: 20.0,
                                                  borderWidth: 1.0,
                                                  buttonSize: 55.0,
                                                  icon: Icon(
                                                    Icons.location_off_outlined,
                                                    color: Color(0xFF00ADEA),
                                                    size: 40.0,
                                                  ),
                                                  onPressed: () async {
                                                    var confirmDialogResponse =
                                                        await showDialog<bool>(
                                                              context: context,
                                                              builder:
                                                                  (alertDialogContext) {
                                                                return AlertDialog(
                                                                  title: Text(
                                                                      'Location Services'),
                                                                  content: Text(
                                                                      'In order to search nearby, this app requires access to your current location.'),
                                                                  actions: [
                                                                    TextButton(
                                                                      onPressed: () => Navigator.pop(
                                                                          alertDialogContext,
                                                                          false),
                                                                      child: Text(
                                                                          'Not Now'),
                                                                    ),
                                                                    TextButton(
                                                                      onPressed: () => Navigator.pop(
                                                                          alertDialogContext,
                                                                          true),
                                                                      child: Text(
                                                                          'Confirm'),
                                                                    ),
                                                                  ],
                                                                );
                                                              },
                                                            ) ??
                                                            false;
                                                    if (confirmDialogResponse) {
                                                      context.pushNamed(
                                                          LocationServicesWidget
                                                              .routeName);
                                                    }
                                                  },
                                                ),
                                              );
                                            } else {
                                              return Row(
                                                mainAxisSize: MainAxisSize.max,
                                                children: [
                                                  Align(
                                                    alignment:
                                                        AlignmentDirectional(
                                                            1.0, 0.0),
                                                    child: Padding(
                                                      padding:
                                                          EdgeInsetsDirectional
                                                              .fromSTEB(
                                                                  0.0,
                                                                  0.0,
                                                                  3.0,
                                                                  0.0),
                                                      child:
                                                          FlutterFlowIconButton(
                                                        borderColor:
                                                            Colors.transparent,
                                                        borderRadius: 20.0,
                                                        borderWidth: 2.0,
                                                        buttonSize: 55.0,
                                                        icon: Icon(
                                                          Icons
                                                              .location_on_outlined,
                                                          color: FlutterFlowTheme
                                                                  .of(context)
                                                              .secondary,
                                                          size: 40.0,
                                                        ),
                                                        onPressed: () async {
                                                          var confirmDialogResponse =
                                                              await showDialog<
                                                                      bool>(
                                                                    context:
                                                                        context,
                                                                    builder:
                                                                        (alertDialogContext) {
                                                                      return AlertDialog(
                                                                        title: Text(
                                                                            'Update Location Services'),
                                                                        content:
                                                                            Text('Would you like to update your current location?'),
                                                                        actions: [
                                                                          TextButton(
                                                                            onPressed: () =>
                                                                                Navigator.pop(alertDialogContext, false),
                                                                            child:
                                                                                Text('Not Now'),
                                                                          ),
                                                                          TextButton(
                                                                            onPressed: () =>
                                                                                Navigator.pop(alertDialogContext, true),
                                                                            child:
                                                                                Text('Confirm'),
                                                                          ),
                                                                        ],
                                                                      );
                                                                    },
                                                                  ) ??
                                                                  false;
                                                          if (confirmDialogResponse) {
                                                            context.pushNamed(
                                                                LocationServicesWidget
                                                                    .routeName);
                                                          }
                                                        },
                                                      ),
                                                    ),
                                                  ),
                                                  Padding(
                                                    padding:
                                                        EdgeInsetsDirectional
                                                            .fromSTEB(0.0, 0.0,
                                                                10.0, 0.0),
                                                    child: Container(
                                                      width: 180.0,
                                                      height: 35.0,
                                                      decoration:
                                                          BoxDecoration(),
                                                      child:
                                                          SingleChildScrollView(
                                                        scrollDirection:
                                                            Axis.horizontal,
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.max,
                                                          children: [
                                                            Align(
                                                              alignment:
                                                                  AlignmentDirectional(
                                                                      -1.0,
                                                                      0.0),
                                                              child:
                                                                  AuthUserStreamWidget(
                                                                builder:
                                                                    (context) =>
                                                                        Text(
                                                                  valueOrDefault(
                                                                      currentUserDocument
                                                                          ?.city,
                                                                      ''),
                                                                  style: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .override(
                                                                        font: GoogleFonts
                                                                            .inter(
                                                                          fontWeight: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontWeight,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontStyle,
                                                                        ),
                                                                        fontSize:
                                                                            25.0,
                                                                        letterSpacing:
                                                                            0.0,
                                                                        fontWeight: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontWeight,
                                                                        fontStyle: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontStyle,
                                                                      ),
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              );
                                            }
                                          },
                                        ),
                                        Padding(
                                          padding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 7.0, 0.0),
                                          child: FFButtonWidget(
                                            onPressed: () async {
                                              context.pushNamed(
                                                  LogInPageWidget.routeName);
                                            },
                                            text: 'Sell',
                                            options: FFButtonOptions(
                                              height: 40.0,
                                              padding: EdgeInsetsDirectional
                                                  .fromSTEB(0.0, 0.0, 0.0, 0.0),
                                              iconPadding: EdgeInsetsDirectional
                                                  .fromSTEB(0.0, 0.0, 0.0, 0.0),
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .secondary,
                                              textStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .labelSmall
                                                      .override(
                                                        font: GoogleFonts.inter(
                                                          fontWeight:
                                                              FontWeight.normal,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelSmall
                                                                  .fontStyle,
                                                        ),
                                                        color: FlutterFlowTheme
                                                                .of(context)
                                                            .primaryBackground,
                                                        fontSize: 25.0,
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FontWeight.normal,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .labelSmall
                                                                .fontStyle,
                                                      ),
                                              elevation: 3.0,
                                              borderSide: BorderSide(
                                                color: Colors.transparent,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8.0),
                                            ),
                                          ),
                                        ),
                                        SizedBox(
                                          height: 35.0,
                                          child: VerticalDivider(
                                            thickness: 2.0,
                                            color: FlutterFlowTheme.of(context)
                                                .primaryText,
                                          ),
                                        ),
                                        Align(
                                          alignment:
                                              AlignmentDirectional(1.0, 0.0),
                                          child: FlutterFlowIconButton(
                                            borderColor: Colors.transparent,
                                            borderRadius: 20.0,
                                            borderWidth: 2.0,
                                            buttonSize: 55.0,
                                            icon: Icon(
                                              Icons.search,
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .secondary,
                                              size: 40.0,
                                            ),
                                            onPressed: () async {
                                              context.pushNamed(
                                                  SearchListingsWidget
                                                      .routeName);
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsetsDirectional.fromSTEB(
                                0.0, 10.0, 0.0, 0.0),
                            child: Column(
                              children: [
                                Align(
                                  alignment: Alignment(0.0, 0),
                                  child: FlutterFlowButtonTabBar(
                                    useToggleButtonStyle: false,
                                    labelStyle: FlutterFlowTheme.of(context)
                                        .titleMedium
                                        .override(
                                          font: GoogleFonts.inter(
                                            fontWeight: FontWeight.w500,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .titleMedium
                                                    .fontStyle,
                                          ),
                                          letterSpacing: 0.0,
                                          fontWeight: FontWeight.w500,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .titleMedium
                                                  .fontStyle,
                                        ),
                                    unselectedLabelStyle: TextStyle(),
                                    labelColor: FlutterFlowTheme.of(context)
                                        .primaryBackground,
                                    unselectedLabelColor:
                                        FlutterFlowTheme.of(context)
                                            .secondaryText,
                                    backgroundColor:
                                        FlutterFlowTheme.of(context).secondary,
                                    unselectedBackgroundColor:
                                        FlutterFlowTheme.of(context).alternate,
                                    borderColor:
                                        FlutterFlowTheme.of(context).secondary,
                                    unselectedBorderColor:
                                        FlutterFlowTheme.of(context).alternate,
                                    borderWidth: 2.0,
                                    borderRadius: 8.0,
                                    elevation: 3.0,
                                    buttonMargin:
                                        EdgeInsetsDirectional.fromSTEB(
                                            8.0, 0.0, 8.0, 0.0),
                                    padding: EdgeInsets.all(4.0),
                                    tabs: [
                                      Tab(
                                        text: 'Community',
                                      ),
                                    ],
                                    controller: _model.tabBarController2,
                                    onTap: (i) async {
                                      [() async {}][i]();
                                    },
                                  ),
                                ),
                                Expanded(
                                  child: TabBarView(
                                    controller: _model.tabBarController2,
                                    children: [
                                      Builder(
                                        builder: (context) {
                                          if (currentUserDocument?.location !=
                                              null) {
                                            return Padding(
                                              padding: EdgeInsetsDirectional
                                                  .fromSTEB(
                                                      5.0, 10.0, 5.0, 0.0),
                                              child: Builder(
                                                builder: (context) {
                                                  final gridView = functions
                                                          .getProductsDistance(
                                                              _model.tempNotMine
                                                                  ?.toList(),
                                                              1000.0,
                                                              currentUserDocument
                                                                  ?.location)
                                                          ?.toList() ??
                                                      [];
                                                  if (gridView.isEmpty) {
                                                    return _MarketEmptyState(
                                                      message1:
                                                          'Nothing for sale nearby',
                                                      message2:
                                                          'Check back soon, new produce gets listed all the time.',
                                                    );
                                                  }

                                                  return GridView.builder(
                                                    padding: EdgeInsets.zero,
                                                    gridDelegate:
                                                        SliverGridDelegateWithFixedCrossAxisCount(
                                                      crossAxisCount: 2,
                                                      crossAxisSpacing: 5.0,
                                                      childAspectRatio: 1.0,
                                                    ),
                                                    scrollDirection:
                                                        Axis.vertical,
                                                    itemCount: gridView.length,
                                                    itemBuilder: (context,
                                                        gridViewIndex) {
                                                      final gridViewItem =
                                                          gridView[
                                                              gridViewIndex];
                                                      return InkWell(
                                                        splashColor:
                                                            Colors.transparent,
                                                        focusColor:
                                                            Colors.transparent,
                                                        hoverColor:
                                                            Colors.transparent,
                                                        highlightColor:
                                                            Colors.transparent,
                                                        onTap: () async {
                                                          context.pushNamed(
                                                            ListingDetailsWidget
                                                                .routeName,
                                                            queryParameters: {
                                                              'listingtoPost':
                                                                  serializeParam(
                                                                gridViewItem
                                                                    .reference,
                                                                ParamType
                                                                    .DocumentReference,
                                                              ),
                                                            }.withoutNulls,
                                                          );
                                                        },
                                                        child: wrapWithModel(
                                                          model: _model
                                                              .listingModels5
                                                              .getModel(
                                                            currentUserUid,
                                                            gridViewIndex,
                                                          ),
                                                          updateCallback: () =>
                                                              safeSetState(
                                                                  () {}),
                                                          child: ListingWidget(
                                                            key: Key(
                                                              'Key9sf_${currentUserUid}',
                                                            ),
                                                            listingPrice:
                                                                valueOrDefault<
                                                                    String>(
                                                              functions
                                                                  .displayValidPrice(
                                                                      gridViewItem
                                                                          .price),
                                                              '0.00',
                                                            ),
                                                            listingName:
                                                                valueOrDefault<
                                                                    String>(
                                                              gridViewItem
                                                                  .title,
                                                              'New Listing',
                                                            ),
                                                            listingImage:
                                                                valueOrDefault<
                                                                    String>(
                                                              gridViewItem
                                                                  .image,
                                                              'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/plantculture-mltpm2/assets/krb97ghfkdfv/applogostransparent2-24.png',
                                                            ),
                                                            listingUnit:
                                                                valueOrDefault<
                                                                    String>(
                                                              gridViewItem
                                                                  .unitType,
                                                              'pound',
                                                            ),
                                                            numUnits:
                                                                valueOrDefault<
                                                                    int>(
                                                              gridViewItem
                                                                  .units,
                                                              0,
                                                            ),
                                                            listing:
                                                                gridViewItem,
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  );
                                                },
                                              ),
                                            );
                                          } else {
                                            return Padding(
                                              padding: EdgeInsetsDirectional
                                                  .fromSTEB(
                                                      5.0, 10.0, 5.0, 0.0),
                                              child: Builder(
                                                builder: (context) {
                                                  final grid5 = _model
                                                          .tempNotMine
                                                          ?.toList() ??
                                                      [];
                                                  if (grid5.isEmpty) {
                                                    return Center(
                                                      child:
                                                          _MarketEmptyState(
                                                        message1:
                                                            'Nothing for sale yet',
                                                        message2:
                                                            'Check back soon, new produce gets listed all the time.',
                                                      ),
                                                    );
                                                  }

                                                  return GridView.builder(
                                                    padding: EdgeInsets.zero,
                                                    gridDelegate:
                                                        SliverGridDelegateWithFixedCrossAxisCount(
                                                      crossAxisCount: 2,
                                                      crossAxisSpacing: 5.0,
                                                      childAspectRatio: 1.0,
                                                    ),
                                                    scrollDirection:
                                                        Axis.vertical,
                                                    itemCount: grid5.length,
                                                    itemBuilder:
                                                        (context, grid5Index) {
                                                      final grid5Item =
                                                          grid5[grid5Index];
                                                      return InkWell(
                                                        splashColor:
                                                            Colors.transparent,
                                                        focusColor:
                                                            Colors.transparent,
                                                        hoverColor:
                                                            Colors.transparent,
                                                        highlightColor:
                                                            Colors.transparent,
                                                        onTap: () async {
                                                          if (grid5Item
                                                                  .seller ==
                                                              currentUserReference) {
                                                            context.pushNamed(
                                                              MyListingWidget
                                                                  .routeName,
                                                              queryParameters: {
                                                                'listingtoPost':
                                                                    serializeParam(
                                                                  grid5Item
                                                                      .reference,
                                                                  ParamType
                                                                      .DocumentReference,
                                                                ),
                                                              }.withoutNulls,
                                                            );
                                                          } else {
                                                            context.pushNamed(
                                                              ListingDetailsWidget
                                                                  .routeName,
                                                              queryParameters: {
                                                                'listingtoPost':
                                                                    serializeParam(
                                                                  grid5Item
                                                                      .reference,
                                                                  ParamType
                                                                      .DocumentReference,
                                                                ),
                                                              }.withoutNulls,
                                                            );
                                                          }
                                                        },
                                                        child: wrapWithModel(
                                                          model: _model
                                                              .listingModels6
                                                              .getModel(
                                                            currentUserUid,
                                                            grid5Index,
                                                          ),
                                                          updateCallback: () =>
                                                              safeSetState(
                                                                  () {}),
                                                          child: ListingWidget(
                                                            key: Key(
                                                              'Keyr3m_${currentUserUid}',
                                                            ),
                                                            listingPrice: functions
                                                                .displayValidPrice(
                                                                    grid5Item
                                                                        .price)!,
                                                            listingName:
                                                                grid5Item.title,
                                                            listingImage:
                                                                grid5Item.image,
                                                            listingUnit:
                                                                grid5Item
                                                                    .unitType,
                                                            numUnits:
                                                                grid5Item.units,
                                                            listing: grid5Item,
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  );
                                                },
                                              ),
                                            );
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Empty state matching Home / Profile: soft blue circle, bold line, grey text.
class _MarketEmptyState extends StatelessWidget {
  const _MarketEmptyState({this.message1, this.message2});

  final String? message1;
  final String? message2;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final blue = theme.secondary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64.0,
              height: 64.0,
              decoration: BoxDecoration(
                color: blue.withOpacity(0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.storefront_outlined, size: 30.0, color: blue),
            ),
            const SizedBox(height: 14.0),
            Text(
              message1 ?? '',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 17.0,
                fontWeight: FontWeight.w600,
                color: theme.primaryText,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              message2 ?? '',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14.0,
                color: theme.secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}