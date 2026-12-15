import 'package:flutter_test/flutter_test.dart';
import 'package:focus/core/blocking/blocking_engine.dart';
import 'package:focus/core/essential_apps.dart';

InstalledApp app(String package, {String? label}) =>
    InstalledApp(package: package, label: label ?? package, category: -1);

void main() {
  test('known payment and authenticator apps are essential', () {
    expect(isEssentialApp(app('com.phonepe.app')), isTrue);
    expect(isEssentialApp(app('com.google.android.apps.nbu.paisa.user')), isTrue);
    expect(isEssentialApp(app('com.azure.authenticator')), isTrue);
  });

  test('payment apps from other countries are essential', () {
    expect(isEssentialApp(app('com.paypal.android.p2pmobile')), isTrue);
    expect(isEssentialApp(app('com.nu.production')), isTrue);
    expect(isEssentialApp(app('com.revolut.revolut')), isTrue);
    expect(isEssentialApp(app('com.globe.gcash.android')), isTrue);
    expect(isEssentialApp(app('com.waze')), isTrue);
  });

  test('bank names in other languages are essential', () {
    expect(isEssentialApp(app('com.x.y', label: 'Banco do Brasil')), isTrue);
    expect(isEssentialApp(app('com.x.y', label: 'Mi Banca')), isTrue);
    expect(isEssentialApp(app('com.x.y', label: '中国银行')), isTrue);
    expect(isEssentialApp(app('com.x.y', label: 'Pix')), isTrue);
  });

  test('apps are essential when their name says so', () {
    expect(isEssentialApp(app('com.x.y', label: 'Example Bank')), isTrue);
    expect(isEssentialApp(app('com.x.y', label: 'Authenticator')), isTrue);
    expect(isEssentialApp(app('com.x.y', label: 'BHIM')), isTrue);
  });

  test('distractions are not essential', () {
    expect(isEssentialApp(app('com.instagram.android', label: 'Instagram')), isFalse);
    expect(isEssentialApp(app('com.netflix.mediaclient', label: 'Netflix')), isFalse);
    expect(isEssentialApp(app('com.example.game', label: 'Bankruptcy Game')), isFalse);
  });
}
