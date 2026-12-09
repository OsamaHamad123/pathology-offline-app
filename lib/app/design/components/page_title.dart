import 'package:flutter/material.dart';

import '../layout.dart';

/// The large title at the top of a tab root (Analyse, History, Atlas,
/// About), with optional actions at the end.
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.actions = const []});
  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.x4, bottom: AppSpace.x2),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}
