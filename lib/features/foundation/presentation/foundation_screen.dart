import 'package:flutter/widgets.dart';

import '../../../design_system/brand_colors.dart';

class FoundationScreen extends StatelessWidget {
  const FoundationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final foreground = dark ? BrandColors.mint : BrandColors.ink;
    return ColoredBox(
      color: dark ? BrandColors.graphite : BrandColors.mint,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 48,
                  height: 4,
                  child: ColoredBox(color: BrandColors.teal),
                ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: Text(
                    'CAKAR',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 44,
                      fontWeight: FontWeight.w700,
                      inherit: false,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Catat Keuangan Harian',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 18,
                    inherit: false,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
