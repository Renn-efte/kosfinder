import 'package:flutter/material.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/utils/formatters.dart';
import 'package:kosfinder/utils/validators.dart';
import 'package:provider/provider.dart';

/// Halaman formulir tambah atau ubah data kos untuk pemilik yang sudah login.
class KosFormScreen extends StatefulWidget {
  const KosFormScreen({super.key, this.initialKos});

  final Kos? initialKos;

  @override
  State<KosFormScreen> createState() => _KosFormScreenState();
}

class _KosFormScreenState extends State<KosFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();
  final TextEditingController _alamatController = TextEditingController();
  final TextEditingController _hargaController = TextEditingController();
  final TextEditingController _kamarController = TextEditingController();
  final TextEditingController _kontakController = TextEditingController();

  final Set<String> _selectedFasilitas = <String>{};

  bool get _isEditMode => widget.initialKos != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialKos;
    if (initial != null) {
      _namaController.text = initial.nama;
      _areaController.text = initial.area;
      _alamatController.text = initial.alamat;
      _hargaController.text = initial.harga.toString();
      _kamarController.text = initial.kamarTersedia.toString();
      _kontakController.text = initial.kontak;
      _selectedFasilitas.addAll(initial.fasilitas);
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _areaController.dispose();
    _alamatController.dispose();
    _hargaController.dispose();
    _kamarController.dispose();
    _kontakController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final ownerId = authProvider.currentUser?.id;
    if (ownerId == null || ownerId.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Sesi pemilik tidak ditemukan. Silakan masuk ulang.'),
          ),
        );
      return;
    }

    final kosProvider = context.read<KosProvider>();
    final selectedList = kFasilitasKos
        .where(_selectedFasilitas.contains)
        .toList(growable: false);

    final nama = _namaController.text.trim();
    final area = _areaController.text.trim();
    final alamat = _alamatController.text.trim();
    final harga = int.parse(_hargaController.text.trim());
    final kamarTersedia = int.parse(_kamarController.text.trim());
    final kontak = _kontakController.text.trim();

    final saved = _isEditMode
        ? await kosProvider.updateKos(
            id: widget.initialKos!.id,
            ownerId: ownerId,
            nama: nama,
            area: area,
            alamat: alamat,
            harga: harga,
            kamarTersedia: kamarTersedia,
            fasilitas: selectedList,
            kontak: kontak,
          )
        : await kosProvider.insertKos(
            ownerId: ownerId,
            nama: nama,
            area: area,
            alamat: alamat,
            harga: harga,
            kamarTersedia: kamarTersedia,
            fasilitas: selectedList,
            kontak: kontak,
          );

    if (!mounted || saved == null) return;
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(_isEditMode ? 'Ubah Kos' : 'Tambah Kos')),
      body: Consumer<KosProvider>(
        builder: (context, kosProvider, _) {
          final isSubmitting = kosProvider.isSubmitting;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (kosProvider.submitErrorMessage != null) ...[
                        _SubmitErrorBanner(
                          message: kosProvider.submitErrorMessage!,
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: _namaController,
                        enabled: !isSubmitting,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nama Kos',
                          hintText: 'Contoh: Kos Melati Indah',
                          border: OutlineInputBorder(),
                        ),
                        validator: KosValidators.validateNama,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _areaController,
                        enabled: !isSubmitting,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Area',
                          hintText: 'Contoh: Kampus Tengah / Singaraja',
                          border: OutlineInputBorder(),
                        ),
                        validator: KosValidators.validateArea,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _alamatController,
                        enabled: !isSubmitting,
                        maxLines: 2,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Alamat Lengkap',
                          hintText: 'Contoh: Jl. Udayana No. 12',
                          border: OutlineInputBorder(),
                        ),
                        validator: KosValidators.validateAlamat,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _hargaController,
                        enabled: !isSubmitting,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Harga per Bulan (IDR)',
                          hintText: 'Contoh: 850000',
                          prefixText: 'Rp ',
                          border: OutlineInputBorder(),
                        ),
                        validator: KosValidators.validateHarga,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _kamarController,
                        enabled: !isSubmitting,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Jumlah Kamar Tersedia',
                          hintText: 'Isi 0 jika penuh',
                          border: OutlineInputBorder(),
                        ),
                        validator: KosValidators.validateKamarTersedia,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Fasilitas',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final item in kFasilitasKos)
                            FilterChip(
                              label: Text(item),
                              selected: _selectedFasilitas.contains(item),
                              onSelected: isSubmitting
                                  ? null
                                  : (selected) {
                                      setState(() {
                                        if (selected) {
                                          _selectedFasilitas.add(item);
                                        } else {
                                          _selectedFasilitas.remove(item);
                                        }
                                      });
                                    },
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _kontakController,
                        enabled: !isSubmitting,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (!isSubmitting) {
                            _submit();
                          }
                        },
                        decoration: const InputDecoration(
                          labelText: 'Nomor WhatsApp / Telepon',
                          hintText: 'Contoh: 081234567890',
                          border: OutlineInputBorder(),
                        ),
                        validator: KosValidators.validateKontak,
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: isSubmitting ? null : _submit,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: isSubmitting
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _isEditMode
                                      ? 'Simpan Perubahan'
                                      : 'Simpan Kos',
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SubmitErrorBanner extends StatelessWidget {
  const _SubmitErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline,
            color: theme.colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
