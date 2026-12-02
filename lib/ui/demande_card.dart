import 'package:flutter/material.dart';
import 'package:telcabo/Tools.dart';
import 'package:telcabo/models/response_get_demandes.dart';
import 'package:telcabo/ui/brand.dart';
import 'package:telcabo/offline/offline_queue.dart';

/// Modern job card used in the demandes list.
///
/// Collapsed: status, client, address, appointment/offer and the two main
/// actions. Expanded: contact & reference details, supervisor assignment and
/// the secondary actions.
class DemandeCard extends StatefulWidget {
  const DemandeCard({
    super.key,
    required this.demande,
    required this.onView,
    required this.onIntervention,
    required this.onPlanifier,
    required this.onAnnuler,
    required this.onCall,
    this.adminSection,
  });

  final Demande demande;
  final VoidCallback onView;
  final VoidCallback onIntervention;
  final VoidCallback onPlanifier;
  final VoidCallback onAnnuler;
  final VoidCallback onCall;
  final Widget? adminSection;

  @override
  State<DemandeCard> createState() => _DemandeCardState();
}

class _DemandeCardState extends State<DemandeCard> {
  bool _expanded = false;

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return "?";
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  String _shortDate(String raw) {
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    const months = [
      "janv.", "févr.", "mars", "avr.", "mai", "juin",
      "juil.", "août", "sept.", "oct.", "nov.", "déc."
    ];
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return "${d.day} ${months[d.month - 1]} · $hh:$mm";
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.demande;
    final color = Tools.getColorByEtatId(d.etatId);
    final offre = Tools.offreName(d.offreId);
    final hasRdv = d.dateRdv.isNotEmpty;
    final rdv = hasRdv ? DateTime.tryParse(d.dateRdv) : null;
    final overdue = d.etatId == Tools.PLANIFIEE &&
        rdv != null &&
        rdv.isBefore(DateTime.now());

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0F1D2433), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      // Stack instead of IntrinsicHeight: same look (status stripe on the
      // left) without a costly second layout pass for every card.
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 5,
            child: ColoredBox(color: color),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 5),
              child: InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: avatar, client, reference, status
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 21,
                            backgroundColor: color.withValues(alpha: 0.14),
                            child: Text(
                              _initials(d.consommateur),
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.consommateur,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.text,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  d.numero,
                                  style: const TextStyle(
                                      color: AppColors.muted, fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusChip(label: d.etatName, color: color),
                          ValueListenableBuilder<Set<String>>(
                            valueListenable: OfflineQueue.pendingDemandes,
                            builder: (context, ids, _) => ids.contains(d.id)
                                ? const StatusChip(
                                    label: "Envoi en attente",
                                    color: Color(0xFFD97706))
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _InfoLine(
                        icon: Icons.location_on_outlined,
                        text: d.adresseComplement1,
                        maxLines: 2,
                      ),
                      if (hasRdv)
                        _InfoLine(
                          icon: Icons.event_outlined,
                          text: "RDV ${_shortDate(d.dateRdv)}"
                              "${overdue ? "  ·  en retard" : ""}",
                          color: overdue ? const Color(0xFFE5484D) : null,
                        ),
                      if (offre.isNotEmpty)
                        _InfoLine(icon: Icons.wifi_rounded, text: offre),

                      // Expanded details
                      AnimatedCrossFade(
                        duration: const Duration(milliseconds: 200),
                        crossFadeState: _expanded
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        firstChild: const SizedBox(width: double.infinity),
                        secondChild: _details(d),
                      ),

                      const SizedBox(height: 8),
                      // Main actions
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: widget.onView,
                              icon: const Icon(Icons.visibility_outlined,
                                  size: 18),
                              label: const Text("Voir"),
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: widget.onIntervention,
                              icon: const Icon(Icons.build_outlined, size: 17),
                              label: const FittedBox(child: Text("Intervention")),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 40),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: _expanded ? "Réduire" : "Plus",
                            onPressed: () =>
                                setState(() => _expanded = !_expanded),
                            icon: AnimatedRotation(
                              turns: _expanded ? 0.5 : 0,
                              duration: const Duration(milliseconds: 200),
                              child: const Icon(Icons.expand_more_rounded),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
      ),
    );
  }

  Widget _details(Demande d) {
    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 110,
                child: Text(label,
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 13)),
              ),
              Expanded(
                child: Text(
                  value.isEmpty ? "—" : value,
                  style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text),
                ),
              ),
            ],
          ),
        );

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 18),
          Row(
            children: [
              Expanded(child: row("Téléphone", d.telMobile)),
              if (d.telMobile.isNotEmpty)
                IconButton.filledTonal(
                  onPressed: widget.onCall,
                  icon: const Icon(Icons.call_rounded, size: 20),
                  tooltip: "Appeler le client",
                ),
            ],
          ),
          row("Case ID", d.parent),
          row("Commande", d.idCommande),
          row("Plaque", d.plaqueName),
          row("Description", d.description),
          if (widget.adminSection != null) ...[
            const SizedBox(height: 4),
            widget.adminSection!,
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: widget.onPlanifier,
                  icon: const Icon(Icons.event_available_outlined, size: 18),
                  label: const Text("Planifier"),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: widget.onAnnuler,
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text("Annuler"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE5484D),
                    side: const BorderSide(color: Color(0x55E5484D)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.text,
    this.maxLines = 1,
    this.color,
  });

  final IconData icon;
  final String text;
  final int maxLines;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: color ?? AppColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color ?? const Color(0xFF374151),
                fontSize: 13.5,
                fontWeight: color != null ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
