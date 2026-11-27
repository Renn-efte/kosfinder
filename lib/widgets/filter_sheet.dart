import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kosfinder/utils/formatters.dart';

/// Nilai kembalian dari [FilterSheet] saat pengguna menekan Terapkan.
class FilterSheetResult {
  const FilterSheetResult({
    this.maxHarga,
    this.fasilitas = const [],
  });

  final int? maxHarga;
  final List<String> fasilitas;
}

/// Modal bottom sheet untuk menyaring daftar kos berdasarkan harga maksimal
/// dan 6 fasilitas tetap dengan logika `AND`.
class FilterSheet extends StatefulWidget {
  const FilterSheet({
    super.key,
    this.initialMaxHarga,
    this.initialFasilitas = const [],
  });

  final int? initialMaxHarga;
  final List<String> initialFasilitas;

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late final TextEditingController _hargaController;
  late final Set<String> _selectedFasilitas;
  String? _hargaError;

  @override
  void initState() {
    super.initState();
    _hargaController = TextEditingController(
      text: widget.initialMaxHarga?.toString() ?? '',
    );
    _selectedFasilitas = widget.initialFasilitas.toSet();
  }

  @override
  void dispose() {
    _hargaController.dispose();
    super.dispose();
  }

  void _resetInputs() {
    setState(() {
      _hargaController.clear();
      _selectedFasilitas.clear();
      _hargaError = null;
    });
  }

  void _apply() {
    final rawHarga = _hargaController.text.trim();
    int? parsedHarga;

    if (rawHarga.isNotEmpty) {
      parsedHarga = int.tryParse(rawHarga);
      if (parsedHarga == null || parsedHarga <= 0) {
        setState(() {
          _hargaError = 'Masukkan harga maksimal lebih dari 0.';
        });
        return;
      }
    }

    final orderedFasilitas = kFasilitasKos
        .where(_selectedFasilitas.contains)
        .toList();

    Navigator.of(context).pop(
      FilterSheetResult(
        maxHarga: parsedHarga,
        fasilitas: orderedFasilitas,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Filter Kos',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _hargaController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Harga Maksimal (Rp / bulan)',
                  hintText: 'Contoh: 1500000',
                  border: const OutlineInputBorder(),
                  errorText: _hargaError,
                  prefixText: 'Rp ',
                  suffixIcon: _hargaController.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Hapus harga maksimal',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() {
                              _hargaController.clear();
                              _hargaError = null;
                            });
                          },
                        )
                      : null,
                ),
                onChanged: (_) {
                  if (_hargaError != null || _hargaController.text.length <= 1) {
                    setState(() {
                      _hargaError = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 20),
              Text(
                'Fasilitas (harus memenuhi semua yang dipilih)',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final fasilitas in kFasilitasKos)
                    FilterChip(
                      label: Text(fasilitas),
                      selected: _selectedFasilitas.contains(fasilitas),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedFasilitas.add(fasilitas);
                          } else {
                            _selectedFasilitas.remove(fasilitas);
                          }
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _resetInputs,
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _apply,
                      child: const Text('Terapkan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
