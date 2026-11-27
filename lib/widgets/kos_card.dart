import 'package:flutter/material.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/utils/formatters.dart';

/// Kartu ringkas informasi kos pada daftar publik (tanpa foto dan tanpa alamat lengkap).
class KosCard extends StatelessWidget {
  const KosCard({
    super.key,
    required this.kos,
    this.onTap,
  });

  final Kos kos;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPenuh = kos.isPenuh;
    final badgeBackground = isPenuh
        ? theme.colorScheme.errorContainer
        : theme.colorScheme.primaryContainer;
    final badgeForeground = isPenuh
        ? theme.colorScheme.onErrorContainer
        : theme.colorScheme.onPrimaryContainer;

    final previewFasilitas = kos.fasilitas.take(3).toList();
    final extraCount = kos.fasilitas.length - previewFasilitas.length;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      kos.nama,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBackground,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      formatStatusKamar(kos.kamarTersedia),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: badgeForeground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      kos.area,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${formatRupiah(kos.harga)} / bulan',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (previewFasilitas.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final fasilitas in previewFasilitas)
                      _FacilityTag(label: fasilitas),
                    if (extraCount > 0)
                      _FacilityTag(label: '+$extraCount lainnya'),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FacilityTag extends StatelessWidget {
  const _FacilityTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall,
      ),
    );
  }
}
