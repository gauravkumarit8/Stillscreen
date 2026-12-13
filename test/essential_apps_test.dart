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
