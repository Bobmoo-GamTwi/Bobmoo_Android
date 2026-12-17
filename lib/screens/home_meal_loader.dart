import 'dart:async';
import 'dart:io';

import 'package:bobmoo/collections/meal_collection.dart';
import 'package:bobmoo/core/exceptions/network_exceptions.dart';
import 'package:bobmoo/repositories/meal_repository.dart';
import 'package:bobmoo/services/widget_update_service.dart';

/// 홈 화면의 식단 조회: Repository 호출, 에러 변환을 담당합니다.
class HomeMealLoader {
  HomeMealLoader({required this.repository, required this.onStale});

  final MealRepository repository;

  /// 오래된 캐시를 대신 보여줄 때 안내 문구를 전달합니다.
  final void Function(String message) onStale;

  Future<List<Meal>> load(DateTime date, {bool forceRefresh = false}) async {
    try {
      final result = forceRefresh
          ? await repository.forceRefreshMeals(date)
          : await repository.getMealsForDateWithSource(date);
      if (!forceRefresh) unawaited(WidgetUpdateService.updateWidget());
      return result.meals;
    } on StaleDataException catch (e) {
      onStale(forceRefresh ? '새로고침에 실패했습니다. 오프라인 정보를 표시합니다.' : e.message);
      return e.staleData;
    } catch (e) {
      if (e is SocketException ||
          e is NetworkException ||
          e is TimeoutException) {
        if (e is TimeoutException || e is RequestTimeoutException) {
          throw const RequestTimeoutException();
        }
        throw const NoConnectivityException();
      }
      if (forceRefresh) throw const UnknownNetworkException();
      rethrow;
    }
  }
}
