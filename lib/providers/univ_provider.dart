import 'dart:convert';

import 'package:bobmoo/constants/storage_keys.dart';
import 'package:bobmoo/locator.dart';
import 'package:bobmoo/models/university.dart';
import 'package:bobmoo/repositories/meal_repository.dart';
import 'package:bobmoo/services/widget_update_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UnivProvider extends ChangeNotifier {
  University? _selectedUniversity;
  bool _isInitialized = false;
  Color? _lastUnivColor; // 마지막으로 선택했던 대학의 Color

  // Getter
  University? get selectedUniversity => _selectedUniversity;
  bool get isInitialized => _isInitialized;

  // 1. 앱 시작 시 딱 한 번 호출해서 상태를 복원합니다.
  Future<void> init() async {
    final prefs = locator<SharedPreferences>();
    String? jsonString = prefs.getString(LocalStorageKeys.selectedUniv);

    if (jsonString != null) {
      University? univ;
      try {
        univ = University.tryFromJson(
          jsonDecode(jsonString) as Map<String, dynamic>?,
        );
      } catch (e) {
        if (kDebugMode) debugPrint('저장된 대학교 JSON 디코딩 실패: $e');
      }

      if (univ != null) {
        _selectedUniversity = univ;
        _lastUnivColor = univ.hexToColor();
      } else {
        if (kDebugMode) debugPrint('저장된 대학교 데이터가 손상되어 삭제합니다.');
        // 깨진 데이터 삭제 및 변수 초기화
        await prefs.remove(LocalStorageKeys.selectedUniv);
        _selectedUniversity = null;
      }
    }

    _isInitialized = true;
    notifyListeners();
  }

  // 2. 대학이 선택되었을 때 호출합니다.
  Future<void> updateUniversity(University? univ) async {
    // 대학이 선택될 때마다 Color 저장 (null로 설정될 때도 이전 Color 유지)
    if (univ != null) {
      _lastUnivColor = univ.hexToColor();
    }

    // 선택한 학교가 이전에 선택한 학교와 같다면? (변경 안함)
    if (_selectedUniversity == univ) {
      return;
    }

    // 캐시 정책 책임은 Repository로 위임합니다.
    await locator<MealRepository>().onSchoolChanged();

    _selectedUniversity = univ;

    // 로컬 저장소에도 저장
    final prefs = locator<SharedPreferences>();
    if (univ != null) {
      await prefs.setString(
        LocalStorageKeys.selectedUniv,
        jsonEncode(univ.toJson()),
      );
    } else {
      await prefs.remove(LocalStorageKeys.selectedUniv);
    }

    // 저장 전에 도착한 이전 학교 응답까지 지우기 위해 한 번 더 비웁니다.
    await locator<MealRepository>().onSchoolChanged();
    await WidgetUpdateService.clear();

    notifyListeners();
  }

  University? get university => _selectedUniversity;

  Color get univColor =>
      university?.hexToColor() ?? _lastUnivColor ?? Colors.blue;
  String get univName => university?.schoolNameK ?? "";
}
