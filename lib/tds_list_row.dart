import 'package:flutter/material.dart';

// 리스트 형태의 UI를 구성하기 위한 토스 디자인 시스템(TDS) 스타일의 컴포넌트
class TdsListRow extends StatelessWidget {
  final Widget? left;
  final Widget contents;
  final Widget? right;
  final VoidCallback? onClick;
  final EdgeInsetsGeometry padding;

  const TdsListRow({
    super.key,
    this.left,
    required this.contents,
    this.right,
    this.onClick,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
  });

  @override
  Widget build(BuildContext context) {
    // left, contents, right 영역을 평면적으로 배치하는 한 줄짜리 레이아웃
    Widget row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (left != null) ...[left!, const SizedBox(width: 16)],
        Expanded(child: contents),
        if (right != null) ...[const SizedBox(width: 16), right!],
      ],
    );

    // 패딩 적용으로 TDS 가이드 문서에 맞는 여백 제공
    Widget content = Padding(padding: padding, child: row);

    // onClick 핸들러가 있을 시 터치 효과(Ripple) 적용
    if (onClick != null) {
      return InkWell(onTap: onClick, child: content);
    }
    return content;
  }
}

// TdsListRow 내부 중앙 배치용 텍스트 컨텐츠 위젯 (top/bottom 형태)
class TdsListRowTexts extends StatelessWidget {
  final String top;
  final String? bottom;

  const TdsListRowTexts({super.key, required this.top, this.bottom});

  @override
  Widget build(BuildContext context) {
    // 상하단 텍스트를 위아래로 쌓아 보여주기 위한 Column 레이아웃
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          top,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFF333D4B), // TDS 텍스트 색상 (진한 회색)
          ),
        ),
        if (bottom != null) ...[
          const SizedBox(height: 4),
          Text(
            bottom!,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xFF8B95A1), // TDS 서브 텍스트 보조 색상 (연한 회색)
            ),
          ),
        ],
      ],
    );
  }
}
