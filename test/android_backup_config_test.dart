import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android Auto Backup is enabled and only includes the app database', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android:allowBackup="true"'));
    expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );

    final legacy = File(
      'android/app/src/main/res/xml/backup_rules.xml',
    ).readAsStringSync();
    expect(legacy, contains('<full-backup-content>'));
    expect(legacy, contains('<include domain="root" path="app_flutter" />'));
    expect(legacy, isNot(contains('domain="sharedpref"')));

    final rules = File(
      'android/app/src/main/res/xml/data_extraction_rules.xml',
    ).readAsStringSync();
    expect(rules, contains('<data-extraction-rules>'));
    expect(rules, contains('<cloud-backup>'));
    expect(rules, contains('<device-transfer>'));
    expect(
      '<include domain="root" path="app_flutter" />'.allMatches(rules).length,
      2,
    );
    expect(rules, isNot(contains('domain="sharedpref"')));
  });

  test('Android manifest wires scheduled local notifications', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
    expect(manifest, contains('android.permission.RECEIVE_BOOT_COMPLETED'));
    expect(
      manifest,
      contains(
        'com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver',
      ),
    );
    expect(
      manifest,
      contains(
        'com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver',
      ),
    );
    expect(
      File(
        'android/app/src/main/res/drawable/ic_stat_reelback.xml',
      ).existsSync(),
      isTrue,
    );
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('isCoreLibraryDesugaringEnabled = true'));
    expect(gradle, contains('desugar_jdk_libs'));
  });
}
