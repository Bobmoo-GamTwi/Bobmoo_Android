abstract class ApiConstants {
  // 서버 주소는 빌드 시 --dart-define=BASE_URL=... 로만 정해집니다.
  static const String baseUrl = String.fromEnvironment('BASE_URL');

  // API 버저닝
  static const String apiVersion = "api/v1";

  // 엔드포인트 URL

  /// "$baseUrl/$apiVersion/schools"
  static String get schools => "$baseUrl/$apiVersion/schools";

  /// "$baseUrl/$apiVersion/menu"
  static String get menu => "$baseUrl/$apiVersion/menu";
}
