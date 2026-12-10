import 'package:flutter/material.dart';

class TraderLevel {
  final String name;
  final int minTrades;
  final IconData icon;

  const TraderLevel(this.name, this.minTrades, this.icon);
}

// Edit names and thresholds here. Keep them in order, lowest first.
const List<TraderLevel> traderLevels = [
  TraderLevel('Seedling', 0, Icons.grass),
  TraderLevel('Sprout', 3, Icons.spa),
  TraderLevel('Gardener', 10, Icons.local_florist),
  TraderLevel('Master Gardener', 25, Icons.park),
];

TraderLevel levelForTrades(int trades) {
  TraderLevel current = traderLevels.first;
  for (final level in traderLevels) {
    if (trades >= level.minTrades) current = level;
  }
  return current;
}

class TraderLevelBadge extends StatelessWidget {
  final int completedTrades;
  final bool small;

  const TraderLevelBadge({
    super.key,
    required this.completedTrades,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final level = levelForTrades(completedTrades);
    final color = Theme.of(context).colorScheme.primary;
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: small ? 6 : 10, vertical: small ? 2 : 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(level.icon, size: small ? 14 : 18, color: color),
          const SizedBox(width: 4),
          Text(
            small ? level.name : '${level.name} · $completedTrades trades',
            style: TextStyle(
                fontSize: small ? 11 : 13,
                color: color,
                fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}