/// 점수를 천 단위 쉼표가 들어간 문자열로 바꾼다. 예: 98000 -> "98,000"
String formatScore(int value) {
  return value.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (match) => ',',
      );
}
