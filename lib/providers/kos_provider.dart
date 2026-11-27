import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

/// Status pemuatan data pada [KosProvider].
enum KosViewState { initial, loading, empty, error, data }

/// Provider untuk mengelola daftar kos publik dan detail kos terpilih.
class KosProvider extends ChangeNotifier {
  KosProvider(this._repository);

  final KosRepository _repository;

  KosViewState _state = KosViewState.initial;
  List<Kos> _kosList = const [];
  String? _errorMessage;

  KosViewState _detailState = KosViewState.initial;
  Kos? _selectedKos;
  String? _detailErrorMessage;

  KosViewState get state => _state;
  List<Kos> get kosList => List.unmodifiable(_kosList);
  String? get errorMessage => _errorMessage;

  KosViewState get detailState => _detailState;
  Kos? get selectedKos => _selectedKos;
  String? get detailErrorMessage => _detailErrorMessage;

  /// Memuat seluruh daftar kos terbaru dari repository.
  Future<void> loadAllKos() async {
    _state = KosViewState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final items = await _repository.fetchAllKos();
      if (items.isEmpty) {
        _kosList = const [];
        _state = KosViewState.empty;
      } else {
        _kosList = items;
        _state = KosViewState.data;
      }
    } catch (error) {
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
