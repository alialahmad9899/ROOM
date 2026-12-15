import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/market_catalog.dart';
import 'package:orbit_ai/domain/market/market_expansion_plan.dart';

void main() {
  test('keeps new markets in the requested order and disabled by default', () {
    final plan = MarketExpansionPlan.initial;

    expect(
      plan.stages.map((stage) => stage.instrumentFamilyId),
      [
        'metal.gold',
        'metal.silver',
        'energy.oil',
        'index.nasdaq100',
      ],
    );
    expect(plan.stages.map((stage) => stage.order), [1, 2, 3, 4]);
    expect(
      plan.stages.every((stage) =>
          stage.status == MarketExpansionDecisionStatus.pendingProviderVerification),
      isTrue,
    );
    expect(
      plan.stages.every((stage) => !stage.enabledForPrivateUse),
      isTrue,
    );
    expect(
      plan.stages.every((stage) => !stage.enabledForExternalDisplay),
      isTrue,
    );
    expect(plan.canEnableStage('metal.gold'), isFalse);
    expect(plan.canEnableStage('metal.silver'), isFalse);
    expect(plan.canEnableStage('energy.oil'), isFalse);
    expect(plan.canEnableStage('index.nasdaq100'), isFalse);
  });

  test('requires an exact selected instrument, verified provider and license', () {
    const incomplete = MarketInstrumentExecutionSpec(
      instrumentId: 'metal.gold.spot.example.XAU.USD',
      symbol: 'XAUUSD',
      displayName: 'Gold / US Dollar',
      baseAsset: 'XAU',
      quoteAsset: 'USD',
      assetClass: MarketAssetClass.metal,
      type: MarketInstrumentType.spot,
      venue: 'EXAMPLE',
      tradingTimezone: 'UTC',
      sessionDescription: '24x5',
      priceTick: 0.01,
      quantityStep: 0.001,
      minimumQuantity: 0.001,
      minimumNotional: 10,
      sourceId: 'example_public',
      licenseStatus: MarketDataLicenseStatus.unverified,
      providerSpecificationVerified: true,
      licenseReviewed: false,
      privateUseAllowed: false,
      externalDisplayAllowed: false,
    );
    expect(incomplete.isEligibleForPrivateUse, isFalse);
    expect(incomplete.isEligibleForExternalDisplay, isFalse);

    const privateApproved = MarketInstrumentExecutionSpec(
      instrumentId: 'metal.gold.spot.example.XAU.USD',
      symbol: 'XAUUSD',
      displayName: 'Gold / US Dollar',
      baseAsset: 'XAU',
      quoteAsset: 'USD',
      assetClass: MarketAssetClass.metal,
      type: MarketInstrumentType.spot,
      venue: 'EXAMPLE',
      tradingTimezone: 'UTC',
      sessionDescription: '24x5',
      priceTick: 0.01,
      quantityStep: 0.001,
      minimumQuantity: 0.001,
      minimumNotional: 10,
      sourceId: 'example_public',
      licenseStatus: MarketDataLicenseStatus.personalUseApproved,
      providerSpecificationVerified: true,
      licenseReviewed: true,
      privateUseAllowed: true,
      externalDisplayAllowed: false,
    );
    expect(privateApproved.isEligibleForPrivateUse, isTrue);
    expect(privateApproved.isEligibleForExternalDisplay, isFalse);
  });

  test('requires display permission for externally displayed market data', () {
    const specification = MarketInstrumentExecutionSpec(
      instrumentId: 'index.nasdaq100.cash.example.NDX.USD',
      symbol: 'NDX',
      displayName: 'Nasdaq-100 Cash Index',
      baseAsset: 'NDX',
      quoteAsset: 'USD',
      assetClass: MarketAssetClass.marketIndex,
      type: MarketInstrumentType.cashIndex,
      venue: 'NASDAQ',
      tradingTimezone: 'America/New_York',
      sessionDescription: 'Regular and extended session details pending',
      priceTick: 0.01,
      quantityStep: 1,
      minimumQuantity: 1,
      minimumNotional: 1,
      sourceId: 'nasdaq_authorized',
      licenseStatus: MarketDataLicenseStatus.displayApproved,
      providerSpecificationVerified: true,
      licenseReviewed: true,
      privateUseAllowed: true,
      externalDisplayAllowed: true,
    );
    expect(specification.isEligibleForPrivateUse, isTrue);
    expect(specification.isEligibleForExternalDisplay, isTrue);
  });

  test('rejects nonsensical price and quantity precision', () {
    const bad = MarketInstrumentExecutionSpec(
      instrumentId: 'metal.gold.spot.example.XAU.USD',
      symbol: 'XAUUSD',
      displayName: 'Gold / US Dollar',
      baseAsset: 'XAU',
      quoteAsset: 'USD',
      assetClass: MarketAssetClass.metal,
      type: MarketInstrumentType.spot,
      venue: 'EXAMPLE',
      tradingTimezone: 'UTC',
      sessionDescription: '24x5',
      priceTick: 0,
      quantityStep: 0.001,
      minimumQuantity: 0.001,
      minimumNotional: 10,
      sourceId: 'example_public',
      licenseStatus: MarketDataLicenseStatus.personalUseApproved,
      providerSpecificationVerified: true,
      licenseReviewed: true,
      privateUseAllowed: true,
      externalDisplayAllowed: false,
    );
    expect(bad.isEligibleForPrivateUse, isFalse);
  });

  test('does not enable a later market before every earlier stage is enabled', () {
    final plan = MarketExpansionPlan.initial;
    expect(plan.canEnableStage('index.nasdaq100'), isFalse);
  });
}
