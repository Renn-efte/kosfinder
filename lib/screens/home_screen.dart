import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/screens/detail_kos_screen.dart';
import 'package:kosfinder/utils/formatters.dart';
import 'package:kosfinder/widgets/filter_sheet.dart';
import 'package:kosfinder/widgets/kos_card.dart';
import 'package:provider/provider.dart';

/// Halaman Jelajah publik yang menampilkan daftar kos terbaru, pencarian teks,
/// serta filter harga maksimal dan fasilitas tanpa perlu login.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.supabaseError});

  final String? supabaseError;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    final hasConfigError =
        widget.supabaseError != null && widget.supabaseError!.isNotEmpty;
    if (!hasConfigError) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final provider = context.read<KosProvider>();
        if (_searchController.text != provider.searchQuery) {
          _searchController.text = provider.searchQuery;
        }
        if (provider.state == KosViewState.initial) {
          provider.loadAllKos();
        }
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      context.read<KosProvider>().searchKos(value);
    });
  }

  void _onSearchSubmitted(String value) {
    _searchDebounce?.cancel();
    context.read<KosProvider>().searchKos(value);
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {});
    context.read<KosProvider>().searchKos('');
  }

  Future<void> _openFilterSheet(KosProvider provider) async {
    final result = await showModalBottomSheet<FilterSheetResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FilterSheet(
        initialMaxHarga: provider.maxHarga,
        initialFasilitas: provider.selectedFasilitas,
      ),
    );
    if (!mounted || result == null) return;

    await provider.applyFilter(
      maxHarga: result.maxHarga,
      clearMaxHarga: result.maxHarga == null,
      fasilitas: result.fasilitas,
    );
  }

  Future<void> _resetAllFilters(KosProvider provider) async {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {});
    await provider.resetFilter();
  }

  @override
  Widget build(BuildContext context) {
    final configError = widget.supabaseError;

    return Scaffold(
      appBar: AppBar(title: const Text('Jelajah')),
      body: configError != null && configError.isNotEmpty
          ? _StatusMessage(
              icon: Icons.cloud_off_outlined,
              message:
                  'Konfigurasi atau koneksi Supabase belum siap:\n$configError',
            )
          : Consumer<KosProvider>(
              builder: (context, provider, _) {
                final activeFilterCount =
                    (provider.maxHarga != null ? 1 : 0) +
                    provider.selectedFasilitas.length;

                return Column(
                  children: [
                    _SearchAndFilterBar(
                      controller: _searchController,
                      activeFilterCount: activeFilterCount,
                      onChanged: _onSearchChanged,
                      onSubmitted: _onSearchSubmitted,
                      onClearSearch: _clearSearch,
                      onOpenFilter: () => _openFilterSheet(provider),
                    ),
                    if (provider.maxHarga != null ||
                        provider.selectedFasilitas.isNotEmpty)
                      _ActiveFilterSummary(
                        maxHarga: provider.maxHarga,
                        fasilitas: provider.selectedFasilitas,
                        onReset: () => _resetAllFilters(provider),
                      ),
                    Expanded(
                      child: _buildBody(context, provider),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildBody(BuildContext context, KosProvider provider) {
    switch (provider.state) {
      case KosViewState.initial:
      case KosViewState.loading:
        return const Center(child: CircularProgressIndicator());
      case KosViewState.error:
        return _StatusMessage(
          icon: Icons.cloud_off_outlined,
          message: provider.errorMessage ?? 'Gagal memuat data kos.',
          actionLabel: 'Coba Lagi',
          onAction: provider.loadAllKos,
        );
      case KosViewState.empty:
        if (provider.hasActiveFilter) {
          return _StatusMessage(
            icon: Icons.search_off_outlined,
            message: 'Tidak ada kos yang sesuai dengan pencarian atau filter.',
            actionLabel: 'Reset Filter',
            onAction: () => _resetAllFilters(provider),
          );
        }
        return _StatusMessage(
          icon: Icons.home_work_outlined,
          message: 'Belum ada data kos yang tersedia.',
          actionLabel: 'Muat Ulang',
          onAction: provider.loadAllKos,
        );
      case KosViewState.data:
        return RefreshIndicator(
          onRefresh: provider.loadAllKos,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemCount: provider.kosList.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final kos = provider.kosList[index];
              return KosCard(
                kos: kos,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DetailKosScreen(kosId: kos.id),
                    ),
                  );
                },
              );
            },
          ),
        );
    }
  }
}

class _SearchAndFilterBar extends StatelessWidget {
  const _SearchAndFilterBar({
    required this.controller,
    required this.activeFilterCount,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClearSearch,
    required this.onOpenFilter,
  });

  final TextEditingController controller;
  final int activeFilterCount;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClearSearch;
  final VoidCallback onOpenFilter;

  @override
  Widget build(BuildContext context) {
    final filterLabel = activeFilterCount > 0
        ? 'Filter ($activeFilterCount)'
        : 'Filter';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              decoration: InputDecoration(
                hintText: 'Cari nama kos, area, atau alamat...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: const OutlineInputBorder(),
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.clear),
                        onPressed: onClearSearch,
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: onOpenFilter,
            icon: const Icon(Icons.tune),
            label: Text(filterLabel),
          ),
        ],
      ),
    );
  }
}

class _ActiveFilterSummary extends StatelessWidget {
  const _ActiveFilterSummary({
    required this.maxHarga,
    required this.fasilitas,
    required this.onReset,
  });

  final int? maxHarga;
  final List<String> fasilitas;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (maxHarga != null)
              Chip(
                label: Text('Maks ${formatRupiah(maxHarga!)}'),
                visualDensity: VisualDensity.compact,
              ),
            for (final item in fasilitas)
              Chip(
                label: Text(item),
                visualDensity: VisualDensity.compact,
              ),
            TextButton(
              onPressed: onReset,
              child: const Text('Reset'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusMessage extends StatelessWidget {
  const _StatusMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
