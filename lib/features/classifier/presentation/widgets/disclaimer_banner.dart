import 'package:flutter/material.dart';

import '../../../../app/design/components/disclaimer.dart';

/// Always-visible reminder that this is a research demo: the design
/// system's [Disclaimer], compact or [expanded] to the long text.
class DisclaimerBanner extends StatelessWidget {
  const DisclaimerBanner({super.key, this.expanded = false});

  final bool expanded;

  @override
  Widget build(BuildContext context) => Disclaimer(
    variant: expanded ? DisclaimerVariant.long : DisclaimerVariant.compact,
  );
}
