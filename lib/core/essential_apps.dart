import 'blocking/blocking_engine.dart';

/// Apps people often need in the middle of a focus session: payments, banking,
/// maps and one-time-code authenticators. Blocking one by accident can lock
/// someone out of money or an account, so the picker warns before blocking
/// them and "select all" skips them.
const essentialPackages = <String>{
  // UPI and wallets
  'com.phonepe.app',
  'com.google.android.apps.nbu.paisa.user',
  'net.one97.paytm',
  'in.org.npci.upiapp',
  'com.dreamplug.androidapp',
  'com.freecharge.android',
  'com.mobikwik_new',
  // Banks
  'com.csam.icici.bank.imobile',
  'com.snapwork.hdfc',
  'com.sbi.SBIFreedomPlus',
  'com.axis.mobile',
  'com.msf.kbank.mobile',
  // Authenticators
  'com.google.android.apps.authenticator2',
  'com.azure.authenticator',
  'com.authy.authy',
  'org.fedorahosted.freeotp',
  'com.twofasapp',
  'com.beemdevelopment.aegis',
  'com.duosecurity.duomobile',
  'com.okta.android.auth',
  // Maps
  'com.google.android.apps.maps',
};

final _essentialLabel = RegExp(r'\b(authenticator|bank|upi|bhim)\b');

/// True for apps the picker should treat with extra care.
bool isEssentialApp(InstalledApp app) =>
    essentialPackages.contains(app.package) ||
    _essentialLabel.hasMatch(app.label.toLowerCase());
