import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

/// Status pemuatan data pada [KosProvider].
enum KosViewState { initial, loading, empty, error, data }

/// Provider untuk mengelola daftar kos publik, pencarian/filter, dan detail kos.
class KosProvider extends ChangeNotifier {
  KosProvider(this._repository);

  final KosRepository _repository;

  KosViewState _state = KosViewState.initial;
  List<Kos> _kosList = const [];
  String? _errorMessage;
  int _listRequestToken = 0;

  String _searchQuery = '';
  int? _maxHarga;
  List<String> _selectedFasilitas = const [];

  KosViewState _detailState = KosViewState.initial;
  Kos? _selectedKos;
  String? _detailErrorMessage;

  KosViewState get state => _state;
  List<Kos> get kosList => List.unmodifiable(_kosList);
  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;
  int? get maxHarga => _maxHarga;
  List<String> get selectedFasilitas => List.unmodifiable(_selectedFasilitas);
  bool get hasActiveFilter =>
      _searchQuery.isNotEmpty ||
      _maxHarga != null ||
      _selectedFasilitas.isNotEmpty;

  KosViewState get detailState => _detailState;
  Kos? get selectedKos => _selectedKos;
  String? get detailErrorMessage => _detailErrorMessage;

  /// Memuat daftar kos publik terbaru dari repository (mengikuti filter aktif bila ada).
  Future<void> loadAllKos() => _fetchKosList();

  /// Memperbarui kata kunci pencarian teks (nama, area, alamat secara *case-insensitive*)
  /// dan memuat ulang daftar kos dengan kombinasi filter aktif (`AND`).
  Future<void> searchKos(String query) {
    _searchQuery = query.trim();
    return _fetchKosList();
  }

  /// Menerapkan kombinasi pencarian teks, harga maksimal, dan fasilitas terpilih (`AND`).
  Future<void> applyFilter({
    String? searchQuery,
    int? maxHarga,
    bool clearMaxHarga = false,
    List<String>? fasilitas,
  }) {
    if (searchQuery != null) {
      _searchQuery = searchQuery.trim();
    }
    if (clearMaxHarga) {
      _maxHarga = null;
    } else if (maxHarga != null) {
      _maxHarga = maxHarga;
    }
    if (fasilitas != null) {
      _selectedFasilitas = KosRepository.normalizeFasilitas(fasilitas);
    }

    return _fetchKosList();
  }

  /// Menghapus seluruh kata kunci pencarian dan filter aktif lalu memuat ulang semua kos.
  Future<void> resetFilter() {
    _searchQuery = '';
    _maxHarga = null;
    _selectedFasilitas = const [];
    return _fetchKosList();
  }

  Future<void> _fetchKosList() async {
    final requestToken = ++_listRequestToken;
    _state = KosViewState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final items = hasActiveFilter
          ? await _repository.fetchFilteredKos(
              searchQuery: _searchQuery,
              maxHarga: _maxHarga,
              fasilitas: _selectedFasilitas,
            )
          : await _repository.fetchAllKos();

      if (requestToken != _listRequestToken) {
        return;
      }

      if (items.isEmpty) {
        _kosList = const [];
        _state = KosViewState.empty;
      } else {
        _kosList = items;
        _state = KosViewState.data;
      }
    } catch (error) {
      if (requestToken != _listRequestToken) {
        return;
      }
      _errorMessage = _mapErrorMessage(error);
      _state = KosViewState.error;
    }

    notifyListeners();
  }

  /// Memuat detail kos berdasarkan [id] dari repository.
  Future<void> loadKosById(String id) async {
    _detailState = KosViewState.loading;
    _detailErrorMessage = null;
    _selectedKos = null;
    notifyListeners();

    try {
      final kos = await _repository.fetchKosById(id);
      if (kos == null) {
        _detailState = KosViewState.empty;
        _detailErrorMessage = 'Data kos tidak ditemukan.';
      } else {
        _selectedKos = kos;
        _detailState = KosViewState.data;
      }
    } catch (error) {
      _detailErrorMessage = _mapErrorMessage(error);
      _detailState = KosViewState.error;
    }

    notifyListeners();
  }

  String _mapErrorMessage(Object error) {
    if (error is TimeoutException) {
      return 'Koneksi ke server melebihi batas waktu. Silakan coba lagi.';
    }
    return 'Gagal memuat data kos. Periksa koneksi internet Anda lalu coba lagi.';
  }
}
