import 'package:material_ui/material_ui.dart';

class StarRating extends StatelessWidget {
  final int rating;
  final double size;
  final ValueChanged<int>? onRatingChanged;
  const StarRating({
    super.key,
    required this.rating,
    this.size = 22,
    this.onRatingChanged,
  });
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    children: List.generate(5, (index) {
      final value = index + 1;
      final icon = Icon(
        value <= rating ? Icons.star_rounded : Icons.star_border_rounded,
        color: Colors.amber,
        size: size,
      );
      return onRatingChanged == null
          ? icon
          : IconButton(
              tooltip: 'Avaliar com $value estrela(s)',
              onPressed: () => onRatingChanged!(value),
              icon: icon,
            );
    }),
  );
}
