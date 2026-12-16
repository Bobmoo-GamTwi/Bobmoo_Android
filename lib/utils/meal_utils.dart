import 'package:bobmoo/utils/hours_parser.dart';
import 'package:bobmoo/collections/meal_collection.dart';
import 'package:bobmoo/collections/restaurant_collection.dart';
import 'package:bobmoo/models/meal_by_cafeteria.dart';
import 'package:bobmoo/models/menu_model.dart';

// 5. 데이터 구조 변환 함수: `List<Meal>` -> `Map<String, List<MealByCafeteria>>`
/// 기존 UI 위젯과 호환시키기 위한 데이터 변환 로직
/// 모든 A, B코스들을 아침, 점심, 저녁으로 분류해서 반환함.
/// 백그라운드에서 사용을 위해 meal_utils.dart로 코드 분리
Map<String, List<MealByCafeteria>> groupMeals(List<Meal> meals) {
  final Map<String, MealByCafeteria> tempMap = {};

  for (var meal in meals) {
    // isarLink를 통해 Restaurant 정보 로드
    final restaurant = meal.restaurant.value;
    if (restaurant == null) continue;

    // 키 생성 (예: "생활관식당_점심")
    final key = '${restaurant.name}_${meal.mealTime.name}';

    // 특정 시간대(점심)을 담을 공간(바구니)가 있는지 확인하고 없으면 빈 바구니를 만듬
    if (!tempMap.containsKey(key)) {
      tempMap[key] = MealByCafeteria(
        cafeteriaName: restaurant.name,
        // MealByCafeteria 모델에 맞게 데이터 채우기
        hours: _createHoursFromRestaurant(restaurant),
        meals: [],
      );
    }
    // MealItem 모델로 변환하여 추가
    tempMap[key]!.meals.add(
      MealItem(course: meal.course, mainMenu: meal.menu, price: meal.price),
    );
  }

  // 최종적으로 시간대별로 그룹화
  final Map<String, List<MealByCafeteria>> grouped = {
    '아침': [],
    '점심': [],
    '저녁': [],
  };
  tempMap.forEach((key, value) {
    if (key.endsWith('breakfast')) grouped['아침']!.add(value);
    if (key.endsWith('lunch')) grouped['점심']!.add(value);
    if (key.endsWith('dinner')) grouped['저녁']!.add(value);
  });

  return grouped;
}

/// Restaurant 객체로부터 Hours 객체를 생성하는 헬퍼 함수
Hours _createHoursFromRestaurant(Restaurant r) {
  return Hours(
    breakfast: r.breakfastHours,
    lunch: r.lunchHours,
    dinner: r.dinnerHours,
  );
}

/// 선택된 날짜의 운영시간(Hours)을 사용해 동적 경계를 계산한 뒤 섹션 순서를 반환합니다.
///
/// 기준:
/// - now < 아침 종료최대 → [아침, 점심, 저녁]
/// - 아침 종료최대 ≤ now < 점심 종료최대 → [점심, 저녁, 아침]
/// - 그 외 → [저녁, 아침, 점심]
List<String> orderedMealTypesByDynamicHours(
  Map<String, List<MealByCafeteria>> groupedMeals,
  DateTime now,
) {
  /// 가장 늦은 종료시간을 저장할 변수 선언
  DateTime? breakfastMaxEnd, lunchMaxEnd, dinnerMaxEnd;

  final allCafeterias = groupedMeals.values.expand((list) => list);

  // 모든 식당의 운영시간을 순회하며 가장 늦은 종료시간 찾기
  for (final cafeteria in allCafeterias) {
    final bEnd = _latestEndFromHoursString(cafeteria.hours.breakfast, now);
    if (bEnd != null) {
      breakfastMaxEnd =
          (breakfastMaxEnd == null || bEnd.isAfter(breakfastMaxEnd))
          ? bEnd
          : breakfastMaxEnd;
    }
    final lEnd = _latestEndFromHoursString(cafeteria.hours.lunch, now);
    if (lEnd != null) {
      lunchMaxEnd = (lunchMaxEnd == null || lEnd.isAfter(lunchMaxEnd))
          ? lEnd
          : lunchMaxEnd;
    }
    final dEnd = _latestEndFromHoursString(cafeteria.hours.dinner, now);
    if (dEnd != null) {
      dinnerMaxEnd = (dinnerMaxEnd == null || dEnd.isAfter(dinnerMaxEnd))
          ? dEnd
          : dinnerMaxEnd;
    }
  }

  List<String> desiredOrder;
  if (breakfastMaxEnd != null && now.isBefore(breakfastMaxEnd)) {
    desiredOrder = ['아침', '점심', '저녁'];
  } else if (lunchMaxEnd != null && now.isBefore(lunchMaxEnd)) {
    desiredOrder = ['점심', '저녁', '아침'];
  } else if (dinnerMaxEnd != null && now.isBefore(dinnerMaxEnd)) {
    desiredOrder = ['저녁', '아침', '점심'];
  } else {
    // 모든 저녁 식당의 운영이 종료된 이후에는 다음 날 아침을 우선으로 보여줍니다.
    desiredOrder = ['아침', '점심', '저녁'];
  }

  final existingTypes = groupedMeals.keys
      .where((k) => groupedMeals[k]!.isNotEmpty)
      .toList();

  final ordered = <String>[];
  // desiredOrder에 있는 순서대로 먼저 정렬 한다.
  for (final t in desiredOrder) {
    if (existingTypes.contains(t)) ordered.add(t);
  }
  // desiredOrder에 포함되지 않았지만
  // existingTypes(실제 존재하는 시간대 ex. 간식)에는 있었던
  // 나머지 시간대들을 이어서 붙인다.
  for (final t in existingTypes) {
    if (!ordered.contains(t)) ordered.add(t);
  }
  return ordered;
}

/// Hours 문자열을 파싱하여 가장 늦은 종료 시각을 구합니다.
DateTime? _latestEndFromHoursString(String s, DateTime now) {
  if (s.trim().isEmpty) return null;
  final ranges = parseTimeRanges(s: s, now: now);
  if (ranges.isEmpty) return null;
  return ranges.map((r) => r.$2).reduce((a, b) => a.isAfter(b) ? a : b);
}
