import 'dart:async';
import 'dart:io';

import 'package:bobmoo/collections/meal_collection.dart';
import 'package:bobmoo/core/exceptions/network_exceptions.dart';
import 'package:bobmoo/repositories/meal_repository.dart';
import 'package:bobmoo/screens/home_analytics_helper.dart';
import 'package:bobmoo/services/analytics_service.dart';
import 'package:bobmoo/services/widget_update_service.dart';

/// 홈 화면의 식단 조회: Repository 호출, 분석 이벤트, 에러 변환을 담당합니다.
class HomeMealLoader {
  HomeMealLoader({
    required this.repository,
    required this.analytics,
    required this.onStale,
  });

  final MealRepository repository;
  final HomeAnalyticsHelper analytics;

  /// 오래된 캐시를 대신 보여줄 때 안내 문구를 전달합니다.
  final void Function(String message) onStale;

  Future<List<Meal>> load(DateTime date, int? schoolId) async {
    final context = analytics.consumeMealRequestContext();
    final mealDate = analytics.toDateKey(date);
    final isRefresh =
        context.requestType == MealApiRequestType.userPullToRefresh;

    void logRequest(MealApiResult result, [MealDataSource? source]) {
      if (schoolId == null) return;
      AnalyticsService.instance.logMealApiRequest(
        schoolId: schoolId,
        mealDate: mealDate,
        requestType: context.requestType,
        changeSource: context.changeSource,
        dataSource: source == null ? null : _toAnalyticsDataSource(source),
        triggerSource: AnalyticsTriggerSource.foreground,
        result: result,
      );
    }

    void logView(MealDataSource source, int mealCount) {
      if (schoolId == null) return;
      AnalyticsService.instance.logViewMeal(
        schoolId: schoolId,
        mealDate: mealDate,
        dateOffset: analytics.dateOffsetFromToday(date),
        dataSource: _toAnalyticsDataSource(source),
        mealCount: mealCount,
      );
    }

    try {
      final result = isRefresh
          ? await repository.forceRefreshMeals(date)
          : await repository.getMealsForDateWithSource(date);
      logRequest(MealApiResult.success, result.dataSource);
      logView(result.dataSource, result.meals.length);
      if (!isRefresh) unawaited(WidgetUpdateService.updateWidget());
      return result.meals;
    } on StaleDataException catch (e) {
      logRequest(MealApiResult.staleData, e.dataSource);
      logView(e.dataSource, e.staleData.length);
      onStale(isRefresh ? '새로고침에 실패했습니다. 오프라인 정보를 표시합니다.' : e.message);
      return e.staleData;
    } catch (e) {
      if (e is SocketException ||
          e is NetworkException ||
          e is TimeoutException) {
        logRequest(MealApiResult.networkError);
        if (e is TimeoutException || e is RequestTimeoutException) {
          throw const RequestTimeoutException();
        }
        throw const NoConnectivityException();
      }
      logRequest(MealApiResult.unknownError);
      if (isRefresh) throw const UnknownNetworkException();
      rethrow;
    }
  }

  AnalyticsDataSource _toAnalyticsDataSource(MealDataSource source) {
    return switch (source) {
      MealDataSource.dbHit => AnalyticsDataSource.dbHit,
      MealDataSource.apiFetched => AnalyticsDataSource.apiFetched,
      MealDataSource.dbStaleFallback => AnalyticsDataSource.dbStaleFallback,
    };
  }
}
