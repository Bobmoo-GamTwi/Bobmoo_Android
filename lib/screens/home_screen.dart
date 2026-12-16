import 'package:bobmoo/collections/meal_collection.dart';
import 'package:bobmoo/locator.dart';
import 'package:bobmoo/providers/univ_provider.dart';
import 'package:bobmoo/repositories/meal_repository.dart';
import 'package:bobmoo/screens/home_analytics_helper.dart';
import 'package:bobmoo/screens/home_meal_loader.dart';
import 'package:bobmoo/services/analytics_service.dart';
import 'package:bobmoo/services/in_app_update_service.dart';
import 'package:bobmoo/services/widget_update_service.dart';
import 'package:bobmoo/ui/components/home/date_swipe_switcher.dart';
import 'package:bobmoo/ui/components/home/home_app_bar.dart';
import 'package:bobmoo/ui/components/meal/meal_list_sliver.dart';
import 'package:bobmoo/ui/components/states/meal_empty_state.dart';
import 'package:bobmoo/ui/components/states/network_error_panel.dart';
import 'package:bobmoo/ui/states/network_error_ui_mapper.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late Future<List<Meal>> _mealFuture;
  UnivProvider? _univProvider;
  VoidCallback? _univListener;
  int? _lastKnownSchoolId;
  Object? _mealLoadError;
  int _requestSeq = 0;

  /// 선택한 날짜 저장할 상태 변수
  DateTime _selectedDate = DateTime.now();

  int _dateTransitionDirection = 1; // 1: 다음날(왼쪽 스와이프), -1: 이전날
  final HomeAnalyticsHelper _analyticsHelper = HomeAnalyticsHelper();
  late final HomeMealLoader _loader = HomeMealLoader(
    repository: locator<MealRepository>(),
    analytics: _analyticsHelper,
    onStale: _showStaleDataSnackbar,
  );

  /// 선택한 날짜의 식단 조회를 시작합니다.
  void _reloadMeals() {
    // 뒤늦게 실패한 이전 요청이 현재 화면에 에러를 띄우지 않도록 순번을 확인합니다.
    final seq = ++_requestSeq;
    _mealLoadError = null;
    // Future가 실패하면 unhandled로 취급되므로 _mealLoadError 기반으로 통제합니다.
    _mealFuture = _loader.load(_selectedDate, _currentSchoolId).catchError((
      Object e,
    ) {
      if (seq == _requestSeq) _mealLoadError = e;
      return <Meal>[];
    });
  }

  /// 화면이 처음 나타날 때 데이터 불러오기
  @override
  void initState() {
    super.initState();
    // 앱 상태를 확인하기 위한 옵저버 할당
    WidgetsBinding.instance.addObserver(this);
    // 앱 시작 시 업데이트 확인
    checkForAppUpdate();
    // initState에서는 setState를 호출하지 않고, Future를 직접 할당합니다.
    _reloadMeals();
  }

  /// 위젯이 영구적으로 제거될때 호출
  @override
  void dispose() {
    if (_univProvider != null && _univListener != null) {
      _univProvider!.removeListener(_univListener!);
    }
    // 옵저버 제거
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 앱의 생명주기 상태 변화를 감지하는 콜백 함수
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // 앱이 포그라운드로 돌아올 때마다 위젯 업데이트
    if (state == AppLifecycleState.resumed) {
      WidgetUpdateService.updateWidget();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final provider = context.read<UnivProvider>();
    // didChangeDependencies는 여러 번 호출될 수 있으므로,
    // 동일 Provider 인스턴스에는 리스너를 중복 등록하지 않습니다.
    if (_univProvider == provider) {
      return;
    }

    // 상위 트리 재구성 등으로 Provider 인스턴스가 교체되면
    // 기존 리스너를 해제한 뒤 새 인스턴스에 재등록합니다.
    if (_univProvider != null && _univListener != null) {
      _univProvider!.removeListener(_univListener!);
    }

    _univProvider = provider;
    _lastKnownSchoolId = provider.selectedUniversity?.schoolId;
    _univListener = _handleUniversityChanged;
    _univProvider!.addListener(_univListener!);
  }

  void _handleUniversityChanged() {
    if (!mounted) return;

    final nextSchoolId = _univProvider?.selectedUniversity?.schoolId;
    // 실제 학교가 바뀐 경우에만 재조회하고,
    // 동일 schoolId 알림은 무시해 불필요한 호출을 막습니다.
    if (nextSchoolId == _lastKnownSchoolId) {
      return;
    }
    _lastKnownSchoolId = nextSchoolId;

    _analyticsHelper.setMealRequestContext(
      requestType: MealApiRequestType.universityChanged,
    );
    // 학교 컨텍스트가 바뀌므로 empty/error 상태 노출 가드를 초기화합니다.
    _analyticsHelper.resetStateExposureGuards();

    setState(() {
      // 학교 변경 직후에는 새 학교의 오늘 식단을 기본 컨텍스트로 보여줍니다.
      _selectedDate = DateUtils.dateOnly(DateTime.now());
      _reloadMeals();
    });
  }

  int? get _currentSchoolId =>
      context.read<UnivProvider>().selectedUniversity?.schoolId;

  void _showStaleDataSnackbar(String message) {
    // SnackBar는 build가 완료된 후에 띄워야 하므로 addPostFrameCallback 사용
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              message,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });
  }

  void _changeDate(DateTime nextDate, AnalyticsChangeSource changeSource) {
    _analyticsHelper.setMealRequestContext(
      requestType: MealApiRequestType.dateChange,
      changeSource: changeSource,
    );
    _analyticsHelper.logDateChangeIfNeeded(
      schoolId: _currentSchoolId,
      previousDate: _selectedDate,
      nextDate: nextDate,
      changeSource: changeSource,
    );
    _analyticsHelper.resetStateExposureGuards();

    setState(() {
      _dateTransitionDirection = nextDate.isAfter(_selectedDate) ? 1 : -1;
      _selectedDate = nextDate;
      _reloadMeals();
    });
  }

  /// Pull-to-Refresh(당겨서 새로고침)을 위한 새로고침 함수
  Future<void> _refreshMeals() async {
    _analyticsHelper.setMealRequestContext(
      requestType: MealApiRequestType.userPullToRefresh,
    );
    setState(_reloadMeals);
  }

  /// 날짜 선택 함수
  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null && picked != _selectedDate && mounted) {
      _changeDate(picked, AnalyticsChangeSource.picker);
    }
  }

  Widget _buildContentSliver(AsyncSnapshot<List<Meal>> snapshot) {
    // 로딩 중
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    // 에러 발생(throw 대신 _mealLoadError로 제어)
    final error = _mealLoadError;
    if (error != null) {
      _analyticsHelper.logErrorStateIfNeeded(
        schoolId: _currentSchoolId,
        selectedDate: _selectedDate,
        error: error,
      );
      final ui = NetworkErrorUiMapper.toUiModel(error);
      return SliverFillRemaining(
        hasScrollBody: false,
        child: NetworkErrorPanel(
          description: ui.description,
          icon: ui.icon,
          actionLabel: ui.actionLabel,
          showCard: true,
          showPullToRefreshHint: true,
          onRetry: null,
        ),
      );
    }
    // 데이터 없을 시 비어있음 표시
    final meals = snapshot.data;
    if (meals == null || meals.isEmpty) {
      _analyticsHelper.logEmptyStateIfNeeded(
        schoolId: _currentSchoolId,
        selectedDate: _selectedDate,
      );
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: MealEmptyState(),
      );
    }
    return MealListSliver(meals: meals, selectedDate: _selectedDate);
  }

  Widget _buildBody() {
    return FutureBuilder<List<Meal>>(
      future: _mealFuture,
      builder: (context, snapshot) {
        return DateSwipeSwitcher(
          direction: _dateTransitionDirection,
          onSwipe: (days) => _changeDate(
            _selectedDate.add(Duration(days: days)),
            AnalyticsChangeSource.swipe,
          ),
          child: CustomScrollView(
            key: ValueKey(DateFormat('yyyy-MM-dd').format(_selectedDate)),
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              CupertinoSliverRefreshControl(
                onRefresh: _refreshMeals,
                builder:
                    (
                      context,
                      refreshState,
                      pulledExtent,
                      refreshTriggerPullDistance,
                      refreshIndicatorExtent,
                    ) {
                      return Container(
                        margin: const EdgeInsets.all(20),
                        padding: EdgeInsets.all(33.h),
                        child: CupertinoActivityIndicator(radius: 10.r),
                      );
                    },
              ),
              _buildContentSliver(snapshot),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // 학교 이름·색상 변경에 맞춰 화면을 다시 그립니다.
    context.watch<UnivProvider>();
    return Scaffold(
      appBar: HomeAppBar(selectedDate: _selectedDate, onDateTap: _selectDate),
      body: _buildBody(),
    );
  }
}
