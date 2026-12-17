import 'package:bobmoo/ui/components/states/status_content.dart';
import 'package:bobmoo/ui/theme/app_colors.dart';
import 'package:bobmoo/ui/theme/app_typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';

/// 등록된 식단이 없을 때의 안내 카드
class MealEmptyState extends StatelessWidget {
  const MealEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        color: AppColors.colorWhite,
        borderRadius: BorderRadius.circular(15.r),
      ),
      child: StatusContent(
        icon: SvgPicture.asset(
          'assets/icons/icon_bob.svg',
          width: 60.w,
        ),
        title: '등록된 식단이 없어요',
        description: Column(
          children: [
            Text(
              '식단 정보가 등록되지 않았어요.',
              textAlign: TextAlign.center,
              style: AppTypography.search.sb15.copyWith(
                color: AppColors.colorGray3,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              '잠시 후 다시 확인해주세요.',
              textAlign: TextAlign.center,
              style: AppTypography.search.sb15.copyWith(
                color: AppColors.colorGray3,
              ),
            ),
          ],
        ),
        bottom: Column(
          children: [
            Icon(
              Icons.arrow_downward,
              color: AppColors.colorGray3,
              size: 32.w,
            ),
            SizedBox(height: 7.h),
            Text(
              "아래로 당겨 새로고침",
              style: AppTypography.button.sb11.copyWith(
                color: AppColors.colorGray3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
