import 'package:flutter/material.dart';

/// 좌우 스와이프를 감지하고, [child]의 key가 바뀌면 슬라이드 전환합니다.
class DateSwipeSwitcher extends StatefulWidget {
  const DateSwipeSwitcher({
    super.key,
    required this.direction,
    required this.onSwipe,
    required this.child,
  });

  /// 1: 다음날(왼쪽 스와이프), -1: 이전날
  final int direction;
  final ValueChanged<int> onSwipe;
  final Widget child;

  @override
  State<DateSwipeSwitcher> createState() => _DateSwipeSwitcherState();
}

class _DateSwipeSwitcherState extends State<DateSwipeSwitcher> {
  static const double _swipeTriggerDistance = 80;
  static const double _maxVisualDragOffset = 90;

  double _horizontalDragOffset = 0;
  bool _isHorizontalDragging = false;

  @override
  Widget build(BuildContext context) {
    final beginX = widget.direction >= 0 ? 0.22 : -0.22;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) {
        setState(() {
          _isHorizontalDragging = true;
        });
      },
      onHorizontalDragUpdate: (details) {
        setState(() {
          _horizontalDragOffset = (_horizontalDragOffset + details.delta.dx)
              .clamp(-_maxVisualDragOffset, _maxVisualDragOffset);
        });
      },
      onHorizontalDragCancel: () {
        setState(() {
          _isHorizontalDragging = false;
          _horizontalDragOffset = 0;
        });
      },
      onHorizontalDragEnd: (_) {
        final dragOffset = _horizontalDragOffset;
        int? dayDelta;

        if (dragOffset.abs() >= _swipeTriggerDistance) {
          dayDelta = dragOffset < 0 ? 1 : -1; // 왼쪽 스와이프=다음 날
        }

        setState(() {
          _isHorizontalDragging = false;
          _horizontalDragOffset = 0;
        });

        if (dayDelta != null) {
          widget.onSwipe(dayDelta);
        }
      },
      child: AnimatedContainer(
        duration: _isHorizontalDragging
            ? Duration.zero
            : const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(_horizontalDragOffset, 0, 0),
        child: ClipRect(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeOutCubic,
            transitionBuilder: (child, animation) {
              final isIncoming = child.key == widget.child.key;
              final slide = isIncoming
                  ? Tween<Offset>(
                      begin: Offset(beginX, 0),
                      end: Offset.zero,
                    ).animate(animation)
                  : Tween<Offset>(
                      begin: Offset.zero,
                      end: Offset(-beginX, 0),
                    ).animate(ReverseAnimation(animation));

              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
