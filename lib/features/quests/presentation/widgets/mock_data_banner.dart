import 'package:material_ui/material_ui.dart';

import '../../../../core/dimensions/dimensions.dart';
import '../../../../core/theme/seele_colors.dart';

class MockDataBanner extends StatelessWidget {
  final String label;

  const MockDataBanner({
    super.key,
    this.label = 'Simulated Mock Data, Discord Gateway API pending',
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          Icons.info_outline_rounded,
          size: 16,
          color: context.seele.muted,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    );
  }
}
