import 'package:flutter/material.dart';

class TdsTab extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onChange;
  final List<TdsTabItem> items;
  final bool isBottomNavigation; // 하단 탭으로 사용할 수 있도록 옵션 제공

  const TdsTab({
    super.key,
    required this.selectedIndex,
    required this.onChange,
    required this.items,
    this.isBottomNavigation = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isBottomNavigation) {
      // 하단 탭일 경우 SafeArea를 포함하고 균등 분할 레이아웃 사용
      return Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: Color(0xFFF2F4F6), // Toss Gray for border
              width: 1.0,
            ),
          ),
        ),
        child: SafeArea(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isSelected = selectedIndex == index;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChange(index),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (item.icon != null) ...[
                          Icon(
                            isSelected
                                ? item.activeIcon ?? item.icon
                                : item.icon,
                            color: isSelected
                                ? const Color(0xFF3182F6) // Toss Blue
                                : const Color(0xFF8B95A1), // TDS 서브 텍스트
                            size: 24,
                          ),
                          const SizedBox(height: 4),
                        ],
                        Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? const Color(0xFF333D4B)
                                : const Color(0xFF8B95A1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      );
    }

    // 기본 TDS Tab (가로 스크롤 가능 또는 텍스트 위주)
    return SizedBox(
      height: 48,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(items.length, (index) {
            final item = items[index];
            final isSelected = selectedIndex == index;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChange(index),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isSelected
                          ? const Color(0xFF333D4B)
                          : Colors.transparent,
                      width: 2.0,
                    ),
                  ),
                ),
                child: Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? const Color(0xFF333D4B)
                        : const Color(0xFF8B95A1),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class TdsTabItem {
  final String label;
  final IconData? icon;
  final IconData? activeIcon;

  const TdsTabItem({required this.label, this.icon, this.activeIcon});
}
