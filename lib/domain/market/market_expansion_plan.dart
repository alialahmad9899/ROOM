import 'market_catalog.dart';

enum MarketExpansionDecisionStatus {
  pendingInstrumentChoice,
  pendingProviderVerification,
  pendingLicenseReview,
  readyForPrivateUse,
  readyForExternalDisplay,
}

class MarketInstrumentExecutionSpec {
  const MarketInstrumentExecutionSpec({
    required this.instrumentId,
    required this.symbol,
    required this.displayName,
    required this.baseAsset,
    required this.quoteAsset,
    required this.assetClass,
    required this.type,
    required this.venue,
    required this.tradingTimezone,
    required this.sessionDescription,
    required this.priceTick,
    required this.quantityStep,
    required this.minimumQuantity,
    required this.minimumNotional,
    required this.sourceId,
    required this.licenseStatus,
    required this.providerSpecificationVerified,
    required this.licenseReviewed,
    required this.privateUseAllowed,
    required this.externalDisplayAllowed,
  });

  final String instrumentId;
  final String symbol;
  final String displayName;
  final String baseAsset;
  final String quoteAsset;
  final MarketAssetClass assetClass;
  final MarketInstrumentType type;
  final String venue;
  final String tradingTimezone;
  final String sessionDescription;
  final double priceTick;
  final double quantityStep;
  final double minimumQuantity;
  final double minimumNotional;
  final String sourceId;
  final MarketDataLicenseStatus licenseStatus;
  final bool providerSpecificationVerified;
  final bool licenseReviewed;
  final bool privateUseAllowed;
  final bool externalDisplayAllowed;

  void validate() {
    if (instrumentId.trim().isEmpty ||
        symbol.trim().isEmpty ||
        displayName.trim().isEmpty ||
        baseAsset.trim().isEmpty ||
        quoteAsset.trim().isEmpty ||
        venue.trim().isEmpty ||
        tradingTimezone.trim().isEmpty ||
        sessionDescription.trim().isEmpty ||
        sourceId.trim().isEmpty) {
      throw const FormatException(
        'Market specification is missing required identity or session fields.',
      );
    }
    if (baseAsset == quoteAsset ||
        symbol != symbol.toUpperCase() ||
        venue != venue.toUpperCase() ||
        !_isPositiveFinite(priceTick) ||
        !_isPositiveFinite(quantityStep) ||
        !_isPositiveFinite(minimumQuantity) ||
        !_isPositiveFinite(minimumNotional)) {
      throw const FormatException(
        'Market specification has invalid symbols, precision or lot limits.',
      );
    }
    if (licenseStatus == MarketDataLicenseStatus.restricted) {
      throw const FormatException('A restricted data source cannot be enabled.');
    }
  }

  bool get isEligibleForPrivateUse {
    try {
      validate();
    } on FormatException {
      return false;
    }
    return providerSpecificationVerified &&
        licenseReviewed &&
        privateUseAllowed &&
        (licenseStatus == MarketDataLicenseStatus.personalUseApproved ||
            licenseStatus == MarketDataLicenseStatus.displayApproved);
  }

  bool get isEligibleForExternalDisplay {
    try {
      validate();
    } on FormatException {
      return false;
    }
    return providerSpecificationVerified &&
        licenseReviewed &&
        externalDisplayAllowed &&
        licenseStatus == MarketDataLicenseStatus.displayApproved;
  }
}

class MarketExpansionStage {
  const MarketExpansionStage({
    required this.order,
    required this.instrumentFamilyId,
    required this.displayName,
    required this.assetClass,
    required this.providerReviewNote,
    required this.instrumentDecisionNote,
    this.specification,
  });

  final int order;
  final String instrumentFamilyId;
  final String displayName;
  final MarketAssetClass assetClass;
  final String providerReviewNote;
  final String instrumentDecisionNote;
  final MarketInstrumentExecutionSpec? specification;

  MarketExpansionDecisionStatus get status {
    final config = specification;
    if (config == null) {
      if (instrumentDecisionNote.trim().isNotEmpty) {
        return MarketExpansionDecisionStatus.pendingInstrumentChoice;
      }
      return MarketExpansionDecisionStatus.pendingProviderVerification;
    }
    if (!config.providerSpecificationVerified) {
      return MarketExpansionDecisionStatus.pendingProviderVerification;
    }
    if (!config.licenseReviewed ||
        config.licenseStatus == MarketDataLicenseStatus.unverified) {
      return MarketExpansionDecisionStatus.pendingLicenseReview;
    }
    if (config.isEligibleForExternalDisplay) {
      return MarketExpansionDecisionStatus.readyForExternalDisplay;
    }
    if (config.isEligibleForPrivateUse) {
      return MarketExpansionDecisionStatus.readyForPrivateUse;
    }
    return MarketExpansionDecisionStatus.pendingLicenseReview;
  }

  bool get enabledForPrivateUse =>
      specification?.isEligibleForPrivateUse ?? false;

  bool get enabledForExternalDisplay =>
      specification?.isEligibleForExternalDisplay ?? false;
}

class MarketExpansionPlan {
  MarketExpansionPlan._(Iterable<MarketExpansionStage> stages)
      : stages = List.unmodifiable(stages) {
    if (this.stages.length != 4) {
      throw ArgumentError('The market expansion plan must have four stages.');
    }
    for (var index = 0; index < this.stages.length; index++) {
      final stage = this.stages[index];
      if (stage.order != index + 1 ||
          stage.instrumentFamilyId.trim().isEmpty ||
          stage.displayName.trim().isEmpty ||
          stage.providerReviewNote.trim().isEmpty) {
        throw ArgumentError(
          'Market expansion stage order and metadata are invalid.',
        );
      }
    }
  }

  final List<MarketExpansionStage> stages;

  static MarketExpansionPlan get initial => MarketExpansionPlan._([
        const MarketExpansionStage(
          order: 1,
          instrumentFamilyId: 'metal.gold',
          displayName: 'الذهب',
          assetClass: MarketAssetClass.metal,
          providerReviewNote:
              'Twelve Data مرشح للفحص؛ يجب إثبات الرمز الدقيق ونوع الأداة '
              'والجلسة ومصدر السعر وحقوق الاستخدام قبل التفعيل.',
          instrumentDecisionNote:
              'لم يُحسم بعد: Spot أو Future أو CFD، ولا رمز المزود.',
        ),
        const MarketExpansionStage(
          order: 2,
          instrumentFamilyId: 'metal.silver',
          displayName: 'الفضة',
          assetClass: MarketAssetClass.metal,
          providerReviewNote:
              'Twelve Data مرشح للفحص؛ يجب التحقق من سوق الفضة والرمز '
              'والجلسات والترخيص بصورة مستقلة عن الذهب.',
          instrumentDecisionNote:
              'لم يُحسم بعد نوع الأداة أو الرمز أو venue.',
        ),
        const MarketExpansionStage(
          order: 3,
          instrumentFamilyId: 'energy.oil',
          displayName: 'النفط',
          assetClass: MarketAssetClass.energy,
          providerReviewNote:
              'لا يُفعّل مصدر قبل اختيار Benchmark ومقارنة مواصفات '
              'مزود WTI وBrent وترخيص كل feed.',
          instrumentDecisionNote:
              'يلزم اختيار WTI أو Brent أولاً، ثم تحديد Spot أو Future أو CFD.',
        ),
        const MarketExpansionStage(
          order: 4,
          instrumentFamilyId: 'index.nasdaq100',
          displayName: 'Nasdaq-100',
          assetClass: MarketAssetClass.marketIndex,
          providerReviewNote:
              'يتطلب تحققاً مباشراً من Nasdaq أو مزود مخول، وموافقة '
              'على استخدام بيانات المؤشر والقياس المرجعي إذا لزم.',
          instrumentDecisionNote:
              'يلزم حسم Cash Index أو Futures أو CFD والرمز وال venue.',
        ),
      ]);

  MarketExpansionStage stageById(String id) {
    for (final stage in stages) {
      if (stage.instrumentFamilyId == id) return stage;
    }
    throw StateError('Unknown market expansion stage: $id');
  }

  bool canEnableStage(String instrumentFamilyId) {
    final index = stages.indexWhere(
      (stage) => stage.instrumentFamilyId == instrumentFamilyId,
    );
    if (index < 0) throw StateError('Unknown market expansion stage.');
    if (!stages[index].enabledForPrivateUse) return false;
    for (final prior in stages.take(index)) {
      if (!prior.enabledForPrivateUse) return false;
    }
    return true;
  }
}

bool _isPositiveFinite(double value) => value.isFinite && value > 0;
