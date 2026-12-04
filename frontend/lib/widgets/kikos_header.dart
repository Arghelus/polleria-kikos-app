import 'package:flutter/material.dart';
import '../theme.dart';
import 'kikos_logo.dart';

class KikosHeader extends StatelessWidget implements PreferredSizeWidget {
  const KikosHeader({super.key, required this.title, this.actions = const []});
  final String title;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(82);

  @override
  Widget build(BuildContext context) => AppBar(
        toolbarHeight: 82,
        titleSpacing: 16,
        title: Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
            ),
            const KikosLogo(compact: true),
            const SizedBox(width: 10),
          ],
        ),
        actions: actions,
        backgroundColor: KikosColors.yellow,
      );
}
