import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Lencana status stok atau tipe transaksi yang konsisten.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.icon,
  });

  factory StatusBadge.stockStatus({
    required int quantity,
    required int minThreshold,
    required String unit,
  }) {
    if (quantity <= 0) {
      return StatusBadge(
        label: 'Habis (0 $unit)',
        backgroundColor: AppColors.errorSoft,
        textColor: AppColors.error,
      );
    }
    if (quantity <= minThreshold) {
      return StatusBadge(
        label: '$quantity $unit • Menipis',
        backgroundColor: AppColors.warningSoft,
        textColor: const Color(0xFFB56203),
      );
    }
    return StatusBadge(
      label: '$quantity $unit',
      backgroundColor: AppColors.successSoft,
      textColor: const Color(0xFF0B8A50),
    );
  }

  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
