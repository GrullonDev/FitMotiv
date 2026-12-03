import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bundled Montserrat licence (SIL OFL 1.1), see `assets/fonts/montserrat/`.
const montserratLicenseAsset = 'assets/fonts/montserrat/OFL.txt';

/// Adds licences for bundled assets that are not Dart packages, so they
/// appear on the Licenses page next to the package licences.
void registerAppLicenses({AssetBundle? bundle}) {
  LicenseRegistry.addLicense(() async* {
    final text = await (bundle ?? rootBundle).loadString(
      montserratLicenseAsset,
    );
    yield LicenseEntryWithLineBreaks(const ['Montserrat'], text);
  });
}
