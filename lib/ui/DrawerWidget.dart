import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:telcabo/Tools.dart';
import 'package:telcabo/ui/brand.dart';

import '../LoginWidget.dart';

/// Side menu: user header, filter by state (with counters), logout.
class DrawerWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final demandes = Tools.demandesListSaved?.demandes ?? [];
    final isAdmin = Tools.roleId == "1";

    Widget item({
      required String label,
      required int count,
      required Color color,
      required bool selected,
      required VoidCallback onTap,
      IconData? icon,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: ListTile(
          dense: true,
          selected: selected,
          selectedTileColor: AppColors.primary.withValues(alpha: 0.08),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onTap: onTap,
          leading: icon != null
              ? Icon(icon, color: color, size: 22)
              : Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(left: 6),
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                ),
          minLeadingWidth: 24,
          title: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: AppColors.text,
            ),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: count > 0
                  ? color.withValues(alpha: 0.12)
                  : AppColors.background,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              "$count",
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: count > 0 ? color : AppColors.muted,
              ),
            ),
          ),
        ),
      );
    }

    return Drawer(
      backgroundColor: AppColors.surface,
      child: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
                20, MediaQuery.of(context).padding.top + 20, 20, 20),
            decoration: const BoxDecoration(gradient: AppColors.brandGradient),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BrandLogo(size: 40, showName: false, light: true),
                const SizedBox(height: 14),
                Text(
                  Tools.userName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      Tools.userEmail,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isAdmin ? "Superviseur" : "Technicien",
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 10),
              children: [
                item(
                  label: "Toutes",
                  count: demandes.length,
                  color: AppColors.primary,
                  icon: Icons.inbox_rounded,
                  selected: Tools.currentDemandesEtatFilter.isEmpty,
                  onTap: () {
                    Tools.currentDemandesEtatFilter = "";
                    Navigator.pop(context);
                  },
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(28, 14, 20, 6),
                  child: Text(
                    "PAR ÉTAT",
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                ...Tools.etats.map((etat) {
                  final id = etat["etat"]!;
                  return item(
                    label: etat["title"]!,
                    count: demandes.where((d) => d.etatId == id).length,
                    color: Tools.getColorByEtatId(id),
                    selected: Tools.currentDemandesEtatFilter == id,
                    onTap: () {
                      Tools.currentDemandesEtatFilter = id;
                      Navigator.pop(context);
                    },
                  );
                }),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              onTap: () async {
                final prefs = await SharedPreferences.getInstance();
                prefs.remove('isOnline');
                if (!context.mounted) return;
                Navigator.of(context).pushReplacement(MaterialPageRoute(
                  builder: (_) => LoginForm(),
                ));
              },
              leading:
                  const Icon(Icons.logout_rounded, color: Color(0xFFE5484D)),
              title: const Text(
                "Se déconnecter",
                style: TextStyle(
                    color: Color(0xFFE5484D), fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
