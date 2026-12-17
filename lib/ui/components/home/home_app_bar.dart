import 'package:bobmoo/providers/univ_provider.dart';
import 'package:bobmoo/ui/theme/app_colors.dart';
import 'package:bobmoo/ui/theme/app_typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// 학교 이름, 선택 날짜, 설정 버튼을 보여주는 홈 상단 바
class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeAppBar({
    super.key,
    required this.selectedDate,
    required this.onDateTap,
  });

  final DateTime selectedDate;
  final VoidCallback onDateTap;

  @override
  Size get preferredSize => Size.fromHeight(140.h);

  @override
  Widget build(BuildContext context) {
    final UnivProvider univProvider = context.watch<UnivProvider>();

    return AppBar(
      toolbarHeight: 140.h,
      backgroundColor: univProvider.univColor,
      shadowColor: Colors.black,
      elevation: 4.0,
      surfaceTintColor: Colors.transparent,
      // 스크롤 할 때 색 바뀌는 효과 제거
      scrolledUnderElevation: 0,
      centerTitle: false,
      // Appbar의 기본 여백 제거
      titleSpacing: 0,
      actionsPadding: EdgeInsets.only(right: 24.w),
      title: Padding(
        padding: EdgeInsets.only(left: 20.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 45.h),
            // 앱의 왼쪽 위
            Text(
              univProvider.univName,
              style: AppTypography.head.b30.copyWith(
                color: AppColors.colorWhite,
              ),
            ),
            SizedBox(height: 9.h),
            TextButton(
              style: TextButton.styleFrom(
                backgroundColor: AppColors.colorWhite10,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(59.r),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: 12.w,
                  vertical: 3.h,
                ),
                minimumSize: Size.zero, // 최소 사이즈 제거
                tapTargetSize: MaterialTapTargetSize.shrinkWrap, // 탭 영역을 최소화
              ),
              onPressed: onDateTap,
              child: Text(
                DateFormat(
                  'yyyy년 MM월 dd일 (E)',
                  'ko_KR',
                ).format(selectedDate), // 날짜 포맷
                style: AppTypography.caption.sb11.copyWith(
                  color: AppColors.colorWhite,
                ),
              ),
            ),
            SizedBox(
              height: 13.h,
            ),
          ],
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(
            Icons.menu,
            size: 33.w,
            color: Colors.white,
          ), // 설정 아이콘
          // iconSize: 33.w,
          tooltip: '설정', // 풍선 도움말
          onPressed: () {
            Navigator.of(context).pushNamed('/settings');
          },
          padding: EdgeInsets.zero, // 내부 패딩 제거
          constraints: const BoxConstraints(), // 최소 크기 제한(48px) 제거
          style: IconButton.styleFrom(
            tapTargetSize:
                MaterialTapTargetSize.shrinkWrap, // 3. 터치 영역을 내용물에 딱 맞춤
          ),
        ),
      ],
    );
  }
}
