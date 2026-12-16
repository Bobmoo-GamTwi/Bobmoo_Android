import 'package:bobmoo/utils/app_logger.dart';
import 'package:in_app_update/in_app_update.dart';

/// 인앱 업데이트를 확인하고, 가능하면 유연한 업데이트를 시작합니다.
Future<void> checkForAppUpdate() async {
  try {
    final info = await InAppUpdate.checkForUpdate();
    if (info.updateAvailability == UpdateAvailability.updateAvailable &&
        info.flexibleUpdateAllowed) {
      await InAppUpdate.startFlexibleUpdate();
      await InAppUpdate.completeFlexibleUpdate();
      AppLogger.i('업데이트가 완료되었습니다.', tag: 'UPDATE');
    }
  } catch (e, stackTrace) {
    AppLogger.e('인앱 업데이트 실패', error: e, stackTrace: stackTrace, tag: 'UPDATE');
  }
}
