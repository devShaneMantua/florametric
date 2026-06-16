import 'package:flutter/material.dart';

import '../theme.dart';

class ThresholdSection extends StatelessWidget {
  final String title;
  final String leftLabel;
  final TextEditingController leftCtrl;
  final String rightLabel;
  final TextEditingController rightCtrl;

  const ThresholdSection({
    super.key,
    required this.title,
    required this.leftLabel,
    required this.leftCtrl,
    required this.rightLabel,
    required this.rightCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.containerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MiniNumberField(
                  label: leftLabel,
                  controller: leftCtrl,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniNumberField(
                  label: rightLabel,
                  controller: rightCtrl,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class TemperatureThresholdSection extends StatelessWidget {
  final String title;
  final TextEditingController critLowCtrl;
  final TextEditingController lowCtrl;
  final TextEditingController highCtrl;
  final TextEditingController critHighCtrl;

  const TemperatureThresholdSection({
    super.key,
    required this.title,
    required this.critLowCtrl,
    required this.lowCtrl,
    required this.highCtrl,
    required this.critHighCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.containerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MiniNumberField(
                  label: 'Critical <',
                  controller: critLowCtrl,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniNumberField(
                  label: 'Low <',
                  controller: lowCtrl,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MiniNumberField(
                  label: 'Low >',
                  controller: highCtrl,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniNumberField(
                  label: 'Critical >',
                  controller: critHighCtrl,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Good is between the low limits.',
            style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }
}

class _MiniNumberField extends StatelessWidget {
  final String label;
  final TextEditingController controller;

  const _MiniNumberField({
    required this.label,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: AppTheme.panel,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppTheme.border),
        ),
      ),
    );
  }
}
