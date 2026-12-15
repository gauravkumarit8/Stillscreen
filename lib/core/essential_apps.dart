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
  // Payments and wallets around the world
  'com.paypal.android.p2pmobile',
  'com.venmo',
  'com.squareup.cash',
  'com.zellepay.zelle',
  'com.transferwise.android',
  'com.revolut.revolut',
  'com.google.android.apps.walletnfcrel',
  'com.samsung.android.spay',
  'com.eg.android.AlipayGphone',
  'com.nu.production',
  'br.com.intermedium',
  'com.picpay',
  'com.mercadopago.wallet',
  'com.globe.gcash.android',
  'com.paymaya',
  'id.dana',
  'ovo.id',
  'com.gojek.app',
  'com.safaricom.mpesa.lifestyle',
  // Password managers
  'com.x8bit.bitwarden',
  'com.onepassword.android',
  'com.lastpass.lpandroid',
  // Maps and rides
  'com.google.android.apps.maps',
  'com.waze',
  'com.ubercab',
  'me.lyft.android',
  'com.grabtaxi.passenger',
  'ee.mtakso.client',
  'com.olacabs.customer',
};

// Words in several languages, so the check also works outside English.
final _essentialLabel = RegExp(
  r'\b(authenticator|bank|banco|banque|banca|bankid|upi|bhim|pix|wallet)\b'
  r'|银行|銀行|은행|ธนาคาร',
);

/// True for apps the picker should treat with extra care.
bool isEssentialApp(InstalledApp app) =>
    essentialPackages.contains(app.package) ||
    _essentialLabel.hasMatch(app.label.toLowerCase());
