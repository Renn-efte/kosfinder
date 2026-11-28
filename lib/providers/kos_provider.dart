import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Status pemuatan data pada [KosProvider].
enum KosViewState { initial, loading, empty, error, data }

enum _KosSubmitAction { insert, update, delete }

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

  KosViewState _myKosState = KosViewState.initial;
  List<Kos> _myKosList = const [];
  String? _myKosErrorMessage;
  String? _loadedOwnerId;
  int _myKosRequestToken = 0;

  bool _isSubmitting = false;
  String? _deletingKosId;
  String? _submitErrorMessage;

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

  KosViewState get myKosState => _myKosState;
  List<Kos> get myKosList => List.unmodifiable(_myKosList);
  String? get myKosErrorMessage => _myKosErrorMessage;
  String? get loadedOwnerId => _loadedOwnerId;

  bool get isSubmitting => _isSubmitting;
  String? get deletingKosId => _deletingKosId;
  String? get submitErrorMessage => _submitErrorMessage;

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

  /// Memuat daftar kos milik pemilik [ownerId] dari repository.
  Future<void> loadMyKos(String ownerId) async {
    final normalizedOwnerId = ownerId.trim();
    if (normalizedOwnerId.isEmpty) {
      clearMyKos();
      return;
    }

    final requestToken = ++_myKosRequestToken;
    _loadedOwnerId = normalizedOwnerId;
    _myKosState = KosViewState.loading;
    _myKosErrorMessage = null;
    notifyListeners();

    try {
      final items = await _repository.fetchKosByOwner(normalizedOwnerId);
      if (requestToken != _myKosRequestToken) {
        return;
      }

      if (items.isEmpty) {
        _myKosList = const [];
        _myKosState = KosViewState.empty;
      } else {
        _myKosList = items;
        _myKosState = KosViewState.data;
      }
    } catch (error) {
      if (requestToken != _myKosRequestToken) {
        return;
      }
      _myKosErrorMessage = _mapErrorMessage(error);
      _myKosState = KosViewState.error;
    }

    notifyListeners();
  }

  /// Mengosongkan state daftar Kos Saya (misalnya saat pemilik keluar).
  void clearMyKos() {
    _myKosRequestToken++;
    if (_myKosState == KosViewState.initial &&
        _myKosList.isEmpty &&
        _myKosErrorMessage == null &&
        _loadedOwnerId == null) {
      return;
    }

    _myKosState = KosViewState.initial;
    _myKosList = const [];
    _myKosErrorMessage = null;
    _loadedOwnerId = null;
    notifyListeners();
  }

  /// Menghapus pesan error penyimpanan kos terakhir.
  void clearSubmitError() {
    if (_submitErrorMessage == null) return;
    _submitErrorMessage = null;
    notifyListeners();
  }

  /// Menyimpan kos baru milik [ownerId] lalu menyinkronkan daftar Kos Saya dan daftar publik.
  Future<Kos?> insertKos({
    required String ownerId,
    required String nama,
    required String area,
    required String alamat,
    required int harga,
    required int kamarTersedia,
    required List<String> fasilitas,
    required String kontak,
  }) async {
    if (_isSubmitting) return null;

    _isSubmitting = true;
    _submitErrorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.insertKos(
        ownerId: ownerId,
        nama: nama,
        area: area,
        alamat: alamat,
        harga: harga,
        kamarTersedia: kamarTersedia,
        fasilitas: fasilitas,
        kontak: kontak,
      );

      _syncInsertedKos(created);
      _isSubmitting = false;
      notifyListeners();
      return created;
    } catch (error) {
      _submitErrorMessage = _mapSubmitErrorMessage(error);
      _isSubmitting = false;
      notifyListeners();
      return null;
    }
  }

  /// Memperbarui data kos [id] milik [ownerId] lalu menyinkronkan Kos Saya,
  /// daftar publik, dan detail kos terpilih.
  Future<Kos?> updateKos({
    required String id,
    required String ownerId,
    required String nama,
    required String area,
    required String alamat,
    required int harga,
    required int kamarTersedia,
    required List<String> fasilitas,
    required String kontak,
  }) async {
    if (_isSubmitting) return null;

    _isSubmitting = true;
    _submitErrorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.updateKos(
        id: id,
        ownerId: ownerId,
        nama: nama,
        area: area,
        alamat: alamat,
        harga: harga,
        kamarTersedia: kamarTersedia,
        fasilitas: fasilitas,
        kontak: kontak,
      );

      _syncUpdatedKos(updated);
      _isSubmitting = false;
      notifyListeners();
      return updated;
    } catch (error) {
      _submitErrorMessage = _mapSubmitErrorMessage(
        error,
        action: _KosSubmitAction.update,
      );
      _isSubmitting = false;
      notifyListeners();
      return null;
    }
  }

  /// Menghapus permanen kos [id] milik [ownerId] lalu menyinkronkan Kos Saya
  /// dan daftar publik.
  Future<bool> deleteKos({
    required String id,
    required String ownerId,
  }) async {
    if (_isSubmitting) return false;

    _isSubmitting = true;
    _deletingKosId = id;
    _submitErrorMessage = null;
    notifyListeners();

    try {
      await _repository.deleteKos(id: id, ownerId: ownerId);
      _syncDeletedKos(id);
      _isSubmitting = false;
      _deletingKosId = null;
      notifyListeners();
      return true;
    } catch (error) {
      _submitErrorMessage = _mapSubmitErrorMessage(
        error,
        action: _KosSubmitAction.delete,
      );
      _isSubmitting = false;
      _deletingKosId = null;
      notifyListeners();
      return false;
    }
  }

  void _syncInsertedKos(Kos created) {
    if (_loadedOwnerId == null || _loadedOwnerId == created.ownerId) {
      _loadedOwnerId = created.ownerId;
      _myKosList = [
        created,
        ..._myKosList.where((kos) => kos.id != created.id),
      ];
      _myKosState = KosViewState.data;
    }

    if (_state == KosViewState.data || _state == KosViewState.empty) {
      final matchesPublicList = !hasActiveFilter ||
          KosRepository.filterKosLocally(
            [created],
            searchQuery: _searchQuery,
            maxHarga: _maxHarga,
            fasilitas: _selectedFasilitas,
          ).isNotEmpty;

      if (matchesPublicList) {
        _kosList = [
          created,
          ..._kosList.where((kos) => kos.id != created.id),
        ];
        _state = KosViewState.data;
      }
    }
  }

  void _syncUpdatedKos(Kos updated) {
    if (_loadedOwnerId == null || _loadedOwnerId == updated.ownerId) {
      _loadedOwnerId = updated.ownerId;
      final index = _myKosList.indexWhere((kos) => kos.id == updated.id);
      if (index >= 0) {
        final nextList = List<Kos>.from(_myKosList);
        nextList[index] = updated;
        _myKosList = nextList;
      } else {
        _myKosList = [updated, ..._myKosList];
      }
      _myKosState = KosViewState.data;
    }

    if (_state == KosViewState.data || _state == KosViewState.empty) {
      final matchesPublicList = !hasActiveFilter ||
          KosRepository.filterKosLocally(
            [updated],
            searchQuery: _searchQuery,
            maxHarga: _maxHarga,
            fasilitas: _selectedFasilitas,
          ).isNotEmpty;

      final existingIndex = _kosList.indexWhere((kos) => kos.id == updated.id);
      if (matchesPublicList) {
        if (existingIndex >= 0) {
          final nextList = List<Kos>.from(_kosList);
          nextList[existingIndex] = updated;
          _kosList = nextList;
        } else {
          _kosList = [updated, ..._kosList];
        }
        _state = KosViewState.data;
      } else if (existingIndex >= 0) {
        final nextList = List<Kos>.from(_kosList)..removeAt(existingIndex);
        _kosList = nextList;
        _state = nextList.isEmpty ? KosViewState.empty : KosViewState.data;
      }
    }

    if (_selectedKos?.id == updated.id) {
      _selectedKos = updated;
      _detailState = KosViewState.data;
    }
  }

  void _syncDeletedKos(String deletedId) {
    _myKosList = _myKosList.where((kos) => kos.id != deletedId).toList();
    if (_myKosState == KosViewState.data || _myKosState == KosViewState.empty) {
      _myKosState = _myKosList.isEmpty ? KosViewState.empty : KosViewState.data;
    }

    _kosList = _kosList.where((kos) => kos.id != deletedId).toList();
    if (_state == KosViewState.data) {
      _state = _kosList.isEmpty ? KosViewState.empty : KosViewState.data;
    }

    if (_selectedKos?.id == deletedId) {
      _selectedKos = null;
      _detailState = KosViewState.empty;
      _detailErrorMessage = 'Data kos tidak ditemukan.';
    }
  }

  String _mapSubmitErrorMessage(
    Object error, {
    _KosSubmitAction action = _KosSubmitAction.insert,
  }) {
    if (error is TimeoutException) {
      return 'Koneksi ke server melebihi batas waktu. Silakan coba lagi.';
    }
    if (error is PostgrestException) {
      final code = error.code?.toLowerCase() ?? '';
      final message = error.message.toLowerCase();
      if (code == '42501' ||
          code == 'pgrst116' ||
          message.contains('row-level security') ||
          message.contains('permission denied')) {
        switch (action) {
          case _KosSubmitAction.insert:
            return 'Anda tidak memiliki izin untuk menyimpan data kos ini.';
          case _KosSubmitAction.update:
            return 'Anda tidak memiliki izin untuk mengubah data kos ini.';
          case _KosSubmitAction.delete:
            return 'Anda tidak memiliki izin untuk menghapus data kos ini.';
        }
      }
    }
    return action == _KosSubmitAction.delete
        ? 'Gagal menghapus data kos. Periksa koneksi internet Anda lalu coba lagi.'
        : 'Gagal menyimpan data kos. Periksa koneksi internet Anda lalu coba lagi.';
  }

  String _mapErrorMessage(Object error) {
    if (error is TimeoutException) {
      return 'Koneksi ke server melebihi batas waktu. Silakan coba lagi.';
    }
    return 'Gagal memuat data kos. Periksa koneksi internet Anda lalu coba lagi.';
  }
}
