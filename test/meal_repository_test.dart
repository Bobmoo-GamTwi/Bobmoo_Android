import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:bobmoo/collections/meal_collection.dart';
import 'package:bobmoo/collections/menu_cache_status.dart';
import 'package:bobmoo/collections/restaurant_collection.dart';
import 'package:bobmoo/constants/api_constants.dart';
import 'package:bobmoo/constants/storage_keys.dart';
import 'package:bobmoo/models/menu_model.dart';
import 'package:bobmoo/repositories/meal_repository.dart';
import 'package:bobmoo/services/menu_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 학교 이름을 메뉴 이름으로 돌려주는 가짜 서버
class FakeMenuService extends MenuService {
  /// 설정하면 [gate]가 완료될 때까지 응답을 지연합니다.
  Completer<void>? gate;

  @override
  Future<MenuResponse> getMenu(
    DateTime date, {
    required String schoolNameK,
  }) async {
    await gate?.future;
    return MenuResponse.fromJson({
      'date': date.toIso8601String().substring(0, 10),
      'schools': {
        'schoolName': schoolNameK,
        'cafeterias': [
          {
            'name': '학생식당',
            'hours': {'breakfast': '', 'lunch': '11:00-14:00', 'dinner': ''},
            'meals': {
              'lunch': [
                {'course': 'A', 'mainMenu': schoolNameK, 'price': 5000},
              ],
            },
          },
        ],
      },
    });
  }
}

void main() {
  late Isar isar;
  late Directory dir;
  late SharedPreferences prefs;
  late FakeMenuService service;
  late MealRepository repository;
  final today = DateTime.now();

  Future<void> select(String school) => prefs.setString(
    LocalStorageKeys.selectedUniv,
    jsonEncode({'schoolNameK': school}),
  );

  Future<List<String>> menus() async =>
      (await repository.getMealsForDate(today)).map((m) => m.menu).toList();

  setUpAll(() async {
    // 네트워크 다운로드 없이 pub cache의 Isar 네이티브 라이브러리를 사용합니다.
    final config = File('.dart_tool/package_config.json').absolute.uri;
    final packages =
        jsonDecode(File.fromUri(config).readAsStringSync())['packages'] as List;
    final root =
        packages.firstWhere(
              (p) => p['name'] == 'isar_community_flutter_libs',
            )['rootUri']
            as String;
    final libs = config.resolve('$root/');
    await Isar.initializeIsarCore(
      libraries: {
        Abi.windowsX64: libs.resolve('windows/libisar.dll').toFilePath(),
        Abi.linuxX64: libs.resolve('linux/libisar.so').toFilePath(),
        Abi.macosArm64: libs.resolve('macos/libisar.dylib').toFilePath(),
      },
    );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    dir = await Directory.systemTemp.createTemp('bobmoo_test');
    isar = await Isar.open(
      [RestaurantSchema, MealSchema, MenuCacheStatusSchema],
      directory: dir.path,
      inspector: false,
    );
    service = FakeMenuService();
    repository = MealRepository(
      isar: isar,
      menuService: service,
      prefs: prefs,
    );
  });

  tearDown(() async {
    await isar.close(deleteFromDisk: true);
    await dir.delete(recursive: true);
  });

  test('학교를 바꾸면 이전 학교 식단 캐시가 남지 않는다', () async {
    await select('A대');
    expect(await menus(), ['A대']);

    await repository.onSchoolChanged();
    await select('B대');

    expect(await menus(), ['B대']);
    expect(await isar.restaurants.count(), 1);
  });

  test('학교 변경 후 늦게 도착한 이전 학교 응답은 저장하지 않는다', () async {
    await select('A대');
    service.gate = Completer<void>();
    final pending = repository.getMealsForDate(today);

    await repository.onSchoolChanged();
    await select('B대');
    service.gate!.complete();
    await pending;
    service.gate = null;

    expect(await menus(), ['B대']);
  });

  test('API 주소는 BASE_URL 뒤에 /로 경로를 붙인다', () {
    expect(ApiConstants.baseUrl, isEmpty);
    expect(ApiConstants.menu, '/api/v1/menu');
    expect(ApiConstants.schools, '/api/v1/schools');
  });
}
