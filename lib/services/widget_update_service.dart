import 'dart:convert';

import 'package:bobmoo/collections/meal_collection.dart';
import 'package:bobmoo/constants/app_constants.dart';
import 'package:bobmoo/constants/storage_keys.dart';
import 'package:bobmoo/locator.dart';
import 'package:bobmoo/models/all_cafeterias_widget_data.dart';
import 'package:bobmoo/models/meal_widget_data.dart';
import 'package:bobmoo/models/menu_model.dart';
import 'package:bobmoo/models/university.dart';
import 'package:bobmoo/repositories/meal_repository.dart';
import 'package:bobmoo/services/analytics_service.dart';
import 'package:bobmoo/utils/app_logger.dart';
import 'package:bobmoo/utils/meal_utils.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WidgetUpdateService {
  /// 위젯 실행 중복 방지
  static bool _isWidgetUpdateInProgress = false;
  static bool _rerunRequested = false;

  /// 위젯 갱신 로직. 실패하면 false를 반환합니다.
  ///
  /// 갱신 중에 다시 호출되면 버리지 않고 끝난 뒤 한 번 더 실행합니다.
  static Future<bool> updateWidget({
    AnalyticsTriggerSource triggerSource = AnalyticsTriggerSource.foreground,
  }) async {
    if (_isWidgetUpdateInProgress) {
      AppLogger.d("위젯 업데이트 예약: 기존 업데이트 처리 중", tag: "WIDGET");
      _rerunRequested = true;
      AnalyticsService.instance.logWidgetSync(
        triggerSource: triggerSource,
        result: WidgetSyncResult.skippedInProgress,
      );
      return true;
    }

    _isWidgetUpdateInProgress = true;
    try {
      bool succeeded;
      do {
        _rerunRequested = false;
        succeeded = await _updateOnce(triggerSource);
      } while (_rerunRequested);
      return succeeded;
    } finally {
      _isWidgetUpdateInProgress = false;
    }
  }

  /// 학교 변경 시 이전 학교 식단이 위젯에 남지 않도록 비웁니다.
  static Future<void> clear() async {
    try {
      await HomeWidget.saveWidgetData<String>(
        WidgetStorageKeys.widgetData,
        null,
      );
      await refreshAllWidgets();
    } catch (e, stackTrace) {
      AppLogger.e(
        "위젯 초기화 실패",
        error: e,
        stackTrace: stackTrace,
        tag: "WIDGET",
      );
    }
  }

  static Future<bool> _updateOnce(AnalyticsTriggerSource triggerSource) async {
    int? schoolId;
    try {
      final repository = locator<MealRepository>();
      final prefs = locator<SharedPreferences>();

      University? targetUniv;
      // 1. SharedPreferences에서 선택한 학교 정보 가져오기
      final jsonString = prefs.getString(LocalStorageKeys.selectedUniv);

      if (jsonString != null) {
        try {
          final json = jsonDecode(jsonString) as Map<String, dynamic>?;
          targetUniv = University.tryFromJson(json);
        } catch (e, stackTrace) {
          AppLogger.e(
            "대학교 JSON 디코딩 실패",
            error: e,
            stackTrace: stackTrace,
            tag: "WIDGET",
          );
          targetUniv = null;
        }
      }

      // 선택된 학교가 없거나 데이터가 손상되었으면 종료
      if (targetUniv == null) {
        AppLogger.w("선택한 학교가 없어 위젯 업데이트를 스킵합니다.", tag: "WIDGET");
        return true;
      }
      schoolId = targetUniv.schoolId;

      // 1. 날짜에 해당하는 식단 가져오기
      final mealsForWidget = await repository.getMealsForDate(DateTime.now());

      // 조회 중에 학교가 바뀌었으면 저장하지 않습니다.
      if (prefs.getString(LocalStorageKeys.selectedUniv) != jsonString) {
        return true;
      }

      // 2. 식단을 위젯 데이터에 저장할 수 있게 가공하기
      final widgetDatacontainer = _buildWidgetData(mealsForWidget);

      await _saveAllCafeteriasWidgetData(widgetDatacontainer);

      AppLogger.i(
        "${widgetDatacontainer.cafeterias.length}개 식당 위젯 데이터 업데이트 성공!",
        tag: "WIDGET",
      );
      AnalyticsService.instance.logWidgetSync(
        schoolId: schoolId,
        cafeteriaCount: widgetDatacontainer.cafeterias.length,
        triggerSource: triggerSource,
        result: WidgetSyncResult.success,
      );
      return true;
    } catch (e, stackTrace) {
      AppLogger.e(
        "위젯 업데이트 에러",
        error: e,
        stackTrace: stackTrace,
        tag: "WIDGET",
      );
      AnalyticsService.instance.logWidgetSync(
        schoolId: schoolId,
        triggerSource: triggerSource,
        result: WidgetSyncResult.failure,
      );
      return false;
    }
  }

  static AllCafeteriasWidgetData _buildWidgetData(List<Meal> meals) {
    // 데이터를 시간대별로 그룹화
    final groupedMeals = groupMeals(meals);

    // 오늘 운영하는 모든 식당의 고유한 이름과 정보(Hours)를 추출
    final uniqueCafeterias = <String, Hours>{};

    // groupedMeals를 순회하며 key: 식당 value: 운영시간 을 정리함.
    for (final mealByCafeteria in groupedMeals.values.expand((list) => list)) {
      uniqueCafeterias[mealByCafeteria.cafeteriaName] = mealByCafeteria.hours;
    }

    // 각 식당별로 MealWidgetData 객체를 생성하여 리스트에 담기
    final allCafeteriasData = <MealWidgetData>[];
    for (final entry in uniqueCafeterias.entries) {
      allCafeteriasData.add(
        MealWidgetData.fromGrouped(
          date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
          cafeteriaName: entry.key,
          grouped: Map.of(groupedMeals),
          hours: entry.value,
        ),
      );
    }

    return AllCafeteriasWidgetData(cafeterias: allCafeteriasData);
  }

  static Future<void> _saveAllCafeteriasWidgetData(
    AllCafeteriasWidgetData data,
  ) async {
    final jsonString = jsonEncode(data.toJson());
    await HomeWidget.saveWidgetData<String>(
      WidgetStorageKeys.widgetData,
      jsonString,
    );
    await refreshAllWidgets();
  }

  static Future<void> refreshAllWidgets() async {
    await HomeWidget.updateWidget(
      qualifiedAndroidName: mealWidgetReceiverClassName,
    );
    await HomeWidget.updateWidget(
      qualifiedAndroidName: allCafeteriasWidgetReceiverClassName,
    );
  }
}
