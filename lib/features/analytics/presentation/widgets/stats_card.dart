import 'package:flutter/material.dart';

class StatsCard extends StatelessWidget {
  const StatsCard({super.key, required this.rows});
  final List<StatRow> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        child: Column(
          children: rows
              .map(
                (r) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Icon(r.icon, color: r.color, size: 24),
                      const SizedBox(width: 12),
                      Text(
                        r.label,
                        style: const TextStyle(fontSize: 15),
                      ),
                      const Spacer(),
                      Text(
                        r.value,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: r.color,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class StatRow {
  const StatRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color color;
}
