import 'package:material_ui/material_ui.dart';

Widget buildSlider(
  String label,
  double value,
  double min,
  double max,
  Function(double) onChanged, {
  String? description,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 120,
              child: Text(
                '$label:',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
            Expanded(
              child: Slider(
                value: value,
                min: min,
                max: max,
                divisions: 100,
                onChanged: onChanged,
                activeColor: Colors.blue,
                inactiveColor: Colors.grey,
              ),
            ),
            SizedBox(
              width: 50,
              child: Text(
                value.toStringAsFixed(3),
                style: const TextStyle(color: Colors.white70, fontSize: 11),
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
        if (description != null)
          Padding(
            padding: const EdgeInsets.only(left: 120),
            child: Text(
              description,
              style: const TextStyle(color: Colors.white38, fontSize: 10),
            ),
          ),
      ],
    ),
  );
}
