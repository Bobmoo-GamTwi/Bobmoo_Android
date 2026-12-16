import 'package:bobmoo/collections/meal_collection.dart';
import 'package:bobmoo/ui/components/cards/time_grouped_card.dart';
import 'package:bobmoo/utils/meal_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 식단 목록을 보여주는 Sliver
class MealListSliver extends StatelessWidget {
  const MealListSliver({
    super.key,
    required this.meals,
    required this.selectedDate,
  });

  final List<Meal> meals;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context) {
    final groupedMeals = groupMeals(meals);
    final mealTypes = orderedMealTypesByDynamicHours(
      groupedMeals,
      DateTime.now(),
    );

    return SliverPadding(
      padding: EdgeInsets.symmetric(
        horizontal: 21.w,
        vertical: 23.h,
      ),
      sliver: SliverList.builder(
        itemCount: mealTypes.length,

        itemBuilder: (context, index) {
          final mealType = mealTypes[index];
          final mealsByCafeteria = groupedMeals[mealType];

          if (mealsByCafeteria == null || mealsByCafeteria.isEmpty) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: EdgeInsets.only(bottom: 25.h),
            child: TimeGroupedCard(
              title: mealType,
              mealData: mealsByCafeteria,
              selectedDate: selectedDate,
            ),
          );
        },
      ),
    );
  }
}
