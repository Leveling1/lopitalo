// Les anciens noms en majuscules viennent du gabarit du projet : on les garde
// tant qu'il n'y a pas d'accord pour les renommer (voir AGENTS.md).
// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'package:flutter/material.dart';

/// Dimensions de Lopitalo : espacements, rayons, hauteurs, tailles d'écran.
///
/// Aucune dimension n'est écrite en dur dans un écran ou un widget : elles
/// viennent toutes d'ici (directement, ou à travers `app_theme.dart`).
/// Les valeurs reprennent les maquettes validées (page « Version 3 »).
class AppDimens {
  AppDimens._();

  // ===================== Espacements (px logiques) =====================
  static const double space0 = 0;
  static const double space1 = 1;
  static const double space2 = 2;
  static const double space3 = 3;
  static const double space4 = 4;
  static const double space5 = 5;
  static const double space6 = 6;
  static const double space7 = 7;
  static const double space8 = 8;
  static const double space9 = 9;
  static const double space10 = 10;
  static const double space12 = 12;
  static const double space14 = 14;
  static const double space16 = 16;
  static const double space18 = 18;
  static const double space20 = 20;
  static const double space22 = 22;
  static const double space24 = 24;
  static const double space26 = 26;
  static const double space28 = 28;
  static const double space32 = 32;
  static const double space36 = 36;
  static const double space40 = 40;
  static const double space48 = 48;
  static const double space56 = 56;
  static const double space64 = 64;
  static const double space72 = 72;
  static const double space80 = 80;
  static const double space96 = 96;

  /// Marge horizontale des pages sur téléphone.
  static const double pagePadding = space16;

  /// Marge horizontale des pages sur tablette.
  static const double pagePaddingTablet = space24;

  /// Marge des pages sur ordinateur.
  static const double pagePaddingDesktop = space24;

  /// Espace entre deux cartes d'une liste.
  static const double listGap = space12;

  /// Espace entre deux champs d'un formulaire.
  static const double formGap = space16;

  // ===================== Rayons (coins squircle) =====================
  // Les coins sont des squircles (RoundedSuperellipseBorder) : ces rayons
  // donnent la même courbe que `corner-shape: squircle` des maquettes.
  static const double radiusXs = 6;
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double radiusRound = 999;

  // ===================== Traits =====================
  static const double borderThin = 1;
  static const double border = 1.5;
  static const double borderStrong = 2;
  static const double borderSelected = 2.5;
  static const double borderFocus = 2;

  // ===================== Icônes =====================
  static const double iconXs = 14;
  static const double iconSm = 16;
  static const double iconMd = 18;
  static const double iconLg = 20;
  static const double icon = 24;
  static const double iconXl = 28;
  static const double iconHero = 32;
  static const double iconAlarm = 48;

  // ===================== Composants =====================
  /// Zone tactile minimale (AGENTS.md).
  static const double minTouchTarget = 48;

  static const double syncAccountListHeight = 320;
  static const double buttonHeight = 52;
  static const double buttonHeightSmall = 44;
  static const double buttonPaddingH = space24;
  static const double buttonPaddingHSmall = space14;
  static const double buttonPaddingHCompact = space12;
  static const double buttonMinWidth = 64;
  static const double buttonWidthWizard = 220;
  static const double fabSize = 56;

  static const double inputHeight = 52;
  static const double inputHeightLarge = 60;
  static const double inputHeightResult = 56;
  static const double inputPaddingH = space16;
  static const double textAreaMinHeight = 96;

  /// Champ téléphone : drapeau du pays et trait qui le sépare du numéro.
  static const double phoneFlag = 22;
  static const double phoneDividerHeight = 24;

  /// Feuille « Pays » : drapeau d'une ligne et hauteur de la liste
  /// (part de la hauteur de l'écran).
  static const double countryFlag = 28;
  static const double countryListHeightRatio = 0.5;
  static const double otpCellWidth = 44;
  static const double otpCellHeight = 56;
  static const double codeCellWidth = 36;

  static const double chipHeight = 40;
  static const double chipPaddingH = space14;
  static const double segmentHeight = 40;
  static const double tagHeight = 28;
  static const double tagPaddingH = space10;
  static const double priorityHeight = 28;
  static const double priorityHeightSmall = 24;
  static const double priorityHeightTiny = 20;
  static const double priorityHeightTodo = 22;
  static const double badgeSize = 20;
  static const double checkboxSize = 24;
  static const double checkboxSizeLarge = 32;
  static const double switchWidth = 52;
  static const double switchHeight = 32;
  static const double switchKnob = 24;
  static const double radioDot = 7;
  static const double statusDot = 10;
  static const double colorSwatch = 28;
  static const double colorSwatchSmall = 24;

  static const double avatarSm = 32;
  static const double avatar = 40;
  static const double avatarAlert = 44;
  static const double avatarSetting = 40;
  static const double avatarLg = 64;
  static const double iconBox = 48;
  static const double iconBoxLarge = 56;
  static const double iconBoxHero = 72;

  static const double rowMinHeight = 64;
  static const double rowMinHeightSmall = 56;
  static const double settingRowHeight = 60;
  static const double pendingRowHeight = 52;

  // ===================== Barres et navigation =====================
  static const double appBarHeight = 64;
  static const double desktopTopBarHeight = 72;
  static const double bottomNavHeight = 76;
  static const double bottomNavHeightTablet = 80;
  static const double navIndicatorWidth = 56;
  static const double navIndicatorHeight = 4;
  static const double navIconBoxWidth = 48;
  static const double navIconBoxHeight = 32;
  static const double railWidth = 88;
  static const double railItemWidth = 84;
  static const double sideNavWidth = 264;
  static const double sideNavItemHeight = 48;
  static const double tabHeight = 48;
  static const double tabIndicator = 3;
  static const double searchFieldHeight = 44;
  static const double searchFieldWidth = 340;
  static const double stepBarHeight = 4;
  static const double pageDot = 8;
  static const double pageDotActive = 28;
  static const double sheetGrabWidth = 40;
  static const double sheetGrabHeight = 4;
  static const double sheetMargin = space8;
  static const double sideSheetWidth = 400;

  // --- Graphiques ---
  static const double chartLineWidth = 2;
  static const double chartPointRadius = 4.5;
  static const double chartAlertRadius = 5.5;
  static const double chartBarWidth = 3;
  static const double chartCapWidth = 2.5;
  static const double chartCapHalf = 7;
  static const double chartDash = 5;
  static const double chartDashGap = 4;
  static const double chartHeightStay = 74;
  static const double stayTrackWidth = 4;
  static const double stayTick = 5;
  static const double stayEventRadius = 5;
  static const double stayTodayRadius = 8;
  static const double stayTodayStroke = 3;
  static const double qrModules = 25;
  static const double qrFinder = 7;

  // --- Illustrations de l'onboarding : scène de 312 × 296 ---
  static const double illWidth = 312;
  static const double illHeight = 296;
  static const double illScaleTablet = 1.6;
  static const double illScaleDesktop = 1.75;
  static const double illHaloLeft = 26;
  static const double illHaloTop = 18;
  static const double illHaloSize = 260;
  static const double illCardInset = 8;
  static const double illCardPadding = 14;
  static const double illIconBox = 36;
  static const double illIcon = 20;
  static const double illGhostStep = 20;
  static const double illGhostTopStep = 12;
  static const double illMiniPriorityHeight = 18;
  static const double illRadiusMini = 6;
  static const double illBedTileHeight = 62;
  static const double illBedTilePaddingH = 9;
  static const double illFreeIcon = 14;
  static const double illRingSpread = 9;
  static const double illTapSize = 34;
  static const double illTapLeft = 236;
  static const double illTapTop = 72;
  static const double illPatientCardInset = 22;
  static const double illPatientCardTop = 222;
  static const double illNoticeHeight = 66;
  static const double illBedsCardHeight = 196;
  static const double illBellLeft = 122;
  static const double illBellTop = 12;
  static const double illBellSize = 68;
  static const double illBellIcon = 30;
  static const double illRippleScale = 1.9;
  static const double illSecurityTop = 104;
  static const double illSecurityRow = 58;
  static const double illAlertInset = 10;
  static const double illAlertTop1 = 100;
  static const double illAlertTop2 = 176;
  static const double illSkeletonInset = 26;
  static const double illSkeletonTop = 252;
  static const double illSkeletonHeight = 38;
  static const double illSkeletonIcon = 22;
  static const double illSkeletonRadius = 7;
  static const double illSkeletonBar = 8;
  static const double illSkeletonEnd = 34;
  static const double illCounterLine = 15.6;
  static const double illOfflineLeft = 96;
  static const double illOfflineTop = 4;
  static const double illOfflineHeight = 34;
  static const double illOfflineIcon = 18;
  static const double illPhoneLeft1 = 16;
  static const double illPhoneLeft2 = 204;
  static const double illPhoneTop = 58;
  static const double illPhoneWidth = 92;
  static const double illPhoneHeight = 160;
  static const double illPhonePaddingTop = 16;
  static const double illPhonePadding = 9;
  static const double illPhoneGap = 7;
  static const double illNotchLeft = 34;
  static const double illNotchTop = 6;
  static const double illNotchWidth = 24;
  static const double illRowHeight = 22;
  static const double illRowRadius = 7;
  static const double illRowDot = 6;
  static const double illRowBar = 5;
  static const double illLinkLeft = 114;
  static const double illLinkTop = 136;
  static const double illLinkWidth = 84;
  static const double illPacketSize = 30;
  static const double illPacketRadius = 9;
  static const double illPacketTop = 122;
  static const double illPacketLeftA = 106;
  static const double illPacketLeftB = 176;
  static const double illPacketTravel = 70;
  static const double illPhoneLabelTop = 226;
  static const double illPhoneLabelWidth = 110;
  static const double illPhoneLabelLeft1 = 7;
  static const double illPhoneLabelLeft2 = 195;
  static const double illDoneInset = 22;
  static const double illDoneTop = 252;
  static const double illDoneHeight = 40;
  static const double illDoneCheck = 22;
  static const double illEstablishmentGhostTop = 14;
  static const double illEstablishmentCardHeight = 256;
  static const double illServiceRowHeight = 34;
  static const double illChipHeight = 26;
  static const double illChipPaddingH = 9;
  static const double onboardingTopHeight = 60;
  static const double onboardingTopHeightTablet = 120;
  static const double onboardingTextMaxWidth = 304;
  static const double onboardingTextMaxWidthTablet = 520;
  static const double onboardingTextMaxWidthDesktop = 460;
  static const double onboardingActionsWidthTablet = 440;
  static const double onboardingActionsWidthDesktop = 400;
  static const double onboardingPaddingHTablet = 80;
  static const double onboardingDesktopLeftFlex = 760;
  static const double onboardingDesktopRightFlex = 680;
  static const double wordmarkPhone = 26;
  static const double wordmarkTablet = 34;
  static const double wordmarkDesktop = 32;
  static const double wordmarkSideNav = 30;

  // --- Graphiques en barres ---
  static const double hbarLabelWidth = 150;
  static const double hbarValueWidth = 96;
  static const double hbarTrackHeight = 20;
  static const double hbarRowPadding = 7;

  /// Retrait de la barre pleine dans son rail : le contour du rail reste
  /// visible tout autour, et les coins des deux squircles restent
  /// concentriques (rayon intérieur = rayon du rail − retrait).
  static const double hbarInset = 3;
  static const double flowChartWidth = 790;
  static const double flowChartHeight = 200;
  static const double flowChartBase = 170;
  static const double flowChartUnit = 18;
  static const double flowChartLeft = 48;
  static const double flowChartStep = 52;
  static const double flowChartBar = 18;
  static const double flowChartPairGap = 2;
  static const double flowChartBarRadius = 3;
  static const double flowChartAxisLeft = 40;
  static const double flowChartAxisRight = 780;
  static const double flowChartLabelX = 32;
  static const double flowChartLabelShift = 4;
  static const double flowChartTickY = 190;
  static const double legendSwatch = 14;
  static const double legendRadius = 4;

  // --- Accueil ---
  static const double todoBedWidth = 36;
  static const double todoTagInset = 10;
  static const double todoTitleReserve = 96;
  static const double kpiPaddingV = 18;
  static const double homeLeftFlex = 1.15;

  // --- Petite courbe d'évolution ---
  static const double sparkWidth = 88;
  static const double sparkHeight = 34;
  static const double sparkInsetX = 6;
  static const double sparkInsetY = 4;
  static const double sparkStroke = 1.8;
  static const double sparkDot = 3;
  static const double sparkDotAlert = 3.5;
  static const double sparkDotStroke = 1.5;

  // --- Paramètres ---
  static const double subNavWidth = 260;
  static const double settingsListWidth = 320;
  static const double delayBoxHeight = 44;
  static const double settingIconBox = 40;
  static const double securityGridMaxWidth = 960;
  static const double securityDemoHeight = 84;
  static const double securityDemoIconBox = 40;
  static const double securityDemoScreenWidth = 44;
  static const double securityDemoScreenHeight = 60;
  static const double securityDemoTravel = 120;

  // --- Synchronisation ---
  static const double sharePaneWidth = 340;
  static const double viewfinder = 240;
  static const double viewfinderCorner = 48;
  static const double viewfinderStroke = 5;
  static const double viewfinderRadius = 24;
  static const double cameraBottom = 40;

  // --- Historique ---
  static const double eventTimeWidth = 52;
  static const double strikeThickness = 2;
  static const double auditListWidth = 400;

  // --- Personnel ---
  static const double rolesTableWidth = 420;
  static const double staffPaneWidth = 360;
  static const double staffDetailWidth = 440;
  static const double activationCode = 26;

  // --- QR codes ---
  static const double qrSize = 200;
  static const double qrSizeLarge = 220;

  // --- Alertes ---
  static const double alertIconBox = 44;
  static const double alertListWidth = 400;
  static const double reminderIcon = 48;
  static const double headsUpInset = 8;
  static const double headsUpTop = 40;

  // --- Laboratoire ---
  static const double examRowHeight = 56;
  static const double waitMinWidth = 64;
  static const double trackIcon = 14;
  static const double labQueuePaneWidth = 340;
  static const double labEntryPaneWidth = 420;

  // --- Transmissions ---
  static const double taskRowHeight = 64;
  static const double relayBedWidth = 56;
  static const double tasksPaneWidth = 360;
  static const double tasksPaneWidthDesktop = 400;

  // --- Signes vitaux ---
  static const double vitalChartHeight = 230;
  static const double vitalPressureHeight = 250;
  static const double vitalChartLeft = 34;
  static const double vitalPressureLeft = 38;
  static const double sheetRowHeight = 132;
  static const double sheetRowHeightDesktop = 124;
  static const double sheetPressureExtra = 20;
  static const double sheetShortDelta = 12;
  static const double sheetLabelWidth = 120;
  static const double sheetLastBottom = 26;
  static const double valuesPaneWidth = 456;
  static const double painBoxHeight = 44;
  static const double periodSelectorWidth = 300;

  // --- Patients ---
  static const double vitalFlagWidth = 52;
  static const double fabClearance = 88;
  static const double filePaneWidth = 360;
  static const double patientPaneWidth = 440;

  // --- Plan des lits ---
  static const double bedCardMinHeight = 128;
  static const double bedCardFreeMinHeight = 88;
  static const double bedDetailNumber = 24;
  static const double bedSheetNumber = 21;
  static const double actionRowHeight = 56;
  static const double wardPaneWidth = 420;

  // --- Inscription ---
  static const double bedChipMinWidth = 40;
  static const double bedChipHeight = 32;
  static const double wizardStepBox = 32;
  static const double wizardStepsWidth = 320;
  static const double serviceRowPaddingRight = 8;

  // --- Accès ---
  static const double pinDot = 16;
  static const double keypadKey = 72;
  static const double keypadGapV = 14;
  static const double keypadGapH = 28;
  static const double choiceCardMinHeight = 240;
  static const double loginFormWidth = 440;
  static const double loginTextMaxWidth = 520;
  static const double wordmarkLogin = 34;

  /// Bandeau bleu de la connexion (téléphone) : 32 + nom (34) + 28.
  static const double loginBarHeight = 94;
  static const double wordmarkChoiceTablet = 36;
  static const double wordmarkLoginDesktop = 40;
  static const double illScaleLogin = 1.5;
  static const double logoAccess = 48;

  /// Hauteur maximale d'une feuille du bas, en part de l'écran.
  static const double sheetMaxHeightRatio = 0.9;
  static const double progressBarHeight = 10;

  // ===================== Panneaux (tablette, ordinateur) =====================
  static const double paneNarrow = 280;
  static const double paneSettings = 320;
  static const double paneList = 340;
  static const double paneMedium = 360;
  static const double paneDetail = 380;
  static const double paneWide = 400;
  static const double paneLarge = 420;
  static const double paneXLarge = 440;
  static const double paneVitals = 456;
  static const double paneBeds = 420;
  static const double contentMaxWidth = 440;
  static const double readableMaxWidth = 560;
  static const double formMaxWidth = 760;

  // ===================== Tailles d'écran =====================
  /// En dessous : téléphone.
  static const double breakpointTablet = 600;

  /// À partir de cette largeur, sur ordinateur : mise en page « ordinateur ».
  static const double breakpointDesktop = 1024;

  /// À partir de cette largeur, même sur tablette : mise en page « ordinateur ».
  static const double breakpointWideDesktop = 1400;

  // ===================== Gabarit d'origine (conservé) =====================
  static const double BORDER_RADIUS_0 = 0.0;
  static const double BORDER_RADIUS_4 = 4.0;
  static const double BORDER_RADIUS_5 = 5.0;
  static const double BORDER_RADIUS_6 = 6.0;
  static const double BORDER_RADIUS_8 = 8.0;
  static const double BORDER_RADIUS_10 = 10.0;
  static const double BORDER_RADIUS_12 = 12.0;
  static const double BORDER_RADIUS_15 = 15.0;
  static const double BORDER_RADIUS_18 = 18.0;
  static const double BORDER_RADIUS_19 = 19.0;
  static const double BORDER_RADIUS_20 = 20.0;
  static const double BORDER_RADIUS_23 = 23.0;
  static const double BORDER_RADIUS_28 = 28.0;
  static const double BORDER_RADIUS_40 = 40.0;
  static const double BORDER_RADIUS_50 = 50.0;
  static const double BORDER_RADIUS_48 = 48.0;
  static const double BORDER_RADIUS_100 = 100.0;

  static const double PADDING_4 = 4.0;
  static const double PADDING_6 = 6.0;
  static const double PADDING_8 = 8.0;
  static const double PADDING_10 = 10.0;
  static const double PADDING_12 = 12.0;
  static const double PADDING_14 = 14.0;
  static const double PADDING_16 = 16.0;
  static const double PADDING_18 = 18.0;
  static const double PADDING_20 = 20.0;
  static const double PADDING_24 = 24.0;
  static const double PADDING_28 = 28.0;

  static const double MARGIN_4 = 4.0;
  static const double MARGIN_6 = 6.0;
  static const double MARGIN_8 = 8.0;

  static const double MARGIN_10 = 10.0;

  static const double MARGIN_16 = 16.0;
  static const double MARGIN_24 = 24.0;

  static const double extent_ratio_0_34 = 0.34;

  static const double LETTER_SPACING_0_6 = 0.6;

  static const double appbarTabletHeight = 200;

  static const double toolBarHeight = 100;
  static const double toolBarTabletHeight = 120;

  static const double tabBarHeight = 40;
  static const double tabBarHeightAboutCompany = 42;
  static const double widthLogo = 122;
  static const double heightContainerEmployeesStatistic = 156;
  static const double modalHeightDetailRecruiter = 200;
  static const double modalHeightLastNotifications = 350;
  static const double modalHeightDetailDiscount = 350;
  static const double heightMarketStatisticsChart = 380;
  static const double maxHeightOfVideos = 400;

  static const double ELEVATION_2 = 2.0;
  static const double ELEVATION_8 = 8.0;

  static const double THICKNESS_1 = 1.0;

  static const int MAX_LINES_2 = 2;
  static const int MAX_LINES_4 = 4;
  static const int MAX_LINES_6 = 6;
  static const int MAX_LINES_10 = 10;

  static const double SCROLL_START_POSITION = 0.0;

  static const double ASPECT_RATIO_18_9 = 18 / 9;

  static const double RADIUS_0 = 0;
  static const double RADIUS_5 = 5.0;
  static const double RADIUS_10 = 10.0;
  static const double RADIUS_15 = 15.0;
  static const double RADIUS_25 = 25.0;
  static const double RADIUS_30 = 30.0;

  static const paddingAll16 = EdgeInsets.all(16);
  static const paddingAll32 = EdgeInsets.all(32);
  static const paddingV20H32 = EdgeInsets.symmetric(
    vertical: 20,
    horizontal: 32,
  );
  static const paddingH16 = EdgeInsets.symmetric(horizontal: 16);
  static const paddingTop4Bottom10 = EdgeInsets.only(top: 4, bottom: 10);
  static const paddingTop30 = EdgeInsets.only(top: 30);
  static const paddingTop20 = EdgeInsets.only(top: 20);
  static const paddingTop16 = EdgeInsets.only(top: 16);
  static final radiusAll12 = BorderRadius.circular(12);
  static final radiusTop25 = BorderRadius.vertical(top: Radius.circular(25));
}
