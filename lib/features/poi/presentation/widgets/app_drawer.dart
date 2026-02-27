// lib/features/poi/presentation/widgets/app_drawer.dart — Shared navigation drawer.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Navigation drawer shared between the map and list screens.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Colors.indigo),
            child: Text('POI Reminder',
                style: TextStyle(color: Colors.white, fontSize: 24)),
          ),
          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('Carte'),
            onTap: () {
              Navigator.pop(context);
              context.go('/');
            },
          ),
          ListTile(
            leading: const Icon(Icons.list),
            title: const Text('Liste des POI'),
            onTap: () {
              Navigator.pop(context);
              context.go('/list');
            },
          ),
        ],
      ),
    );
  }
}
