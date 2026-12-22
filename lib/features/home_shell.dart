import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'search/search_screen.dart';
import 'tickets/tickets_screen.dart';

/// The two top-level places: looking for a train and the tickets you have.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _tab == 0,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) setState(() => _tab = 0);
    },
    child: Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [SearchScreen(), TicketsScreen()],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.surface,
          border: Border(top: BorderSide(color: context.rail.line)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              _item(0, Icons.search_rounded, 'Cari'),
              _item(1, Icons.confirmation_number_outlined, 'Tiket saya'),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _item(int index, IconData icon, String label) {
    final selected = _tab == index;
    final color = selected ? context.colors.primary : context.rail.muted;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        onTap: () => setState(() => _tab = index),
        child: InkWell(
          onTap: () => setState(() => _tab = index),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 3,
                width: 56,
                color: selected ? context.rail.signal : Colors.transparent,
              ),
              const SizedBox(height: 8),
              Icon(icon, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
