import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_app/cubit/map_states.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapCubit extends Cubit<MapState> {
  MapCubit() : super(MapInitial());

  LatLng? _currentPosition;
  LatLng? get currentPosition => _currentPosition;

  GoogleMapController? _mapController;
  StreamSubscription<Position>? _positionSubscription;

  // Constants
  static const double _defaultZoom = 16.0;
  static const int _distanceFilter = 10;

  /// Initialize location services and start tracking
  Future<void> initLocation() async {
    emit(MapLoading());

    final permissionGranted = await _checkAndRequestPermission();
    if (!permissionGranted) {
      emit(MapError('Location permission denied'));
      return;
    }

    await _getCurrentLocation();
    _startLocationTracking();
  }

  /// Get initial location
  Future<void> _getCurrentLocation() async {
    try {
      log('Fetching initial location...');
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      _updatePosition(position);
    } catch (e) {
      log('Error getting location: $e');
      emit(MapError('Failed to get location: $e'));
    }
  }

  /// Start continuous location tracking
  void _startLocationTracking() {
    log('Starting location updates...');
    
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: _distanceFilter,
      ),
    ).listen(
      _updatePosition,
      onError: (error) {
        log('Location stream error: $error');
        emit(MapError('Location tracking error: $error'));
      },
    );
  }

  /// Update position and emit state
  void _updatePosition(Position position) {
    _currentPosition = LatLng(position.latitude, position.longitude);
    emit(UserLocationUpdated(_currentPosition!));
    _moveCameraToCurrentPosition();
  }

  /// Move camera to current position
  Future<void> _moveCameraToCurrentPosition() async {
    if (_mapController == null || _currentPosition == null) return;

    try {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(_currentPosition!, _defaultZoom),
      );
    } catch (e) {
      log('Error moving camera: $e');
    }
  }

  /// Handle map creation
  Future<void> onMapCreated(GoogleMapController controller) async {
    _mapController = controller;
    
    if (_currentPosition != null) {
      await _moveCameraToCurrentPosition();
    }
    
    emit(MapReady());
  }

  /// Check and request location permission
  Future<bool> _checkAndRequestPermission() async {
    log('Checking location permission...');

    // Check if location service is enabled
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      log('Location service is disabled');
      await Geolocator.openLocationSettings();
      return false;
    }

    // Check permission status
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        log('Location permission denied');
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      log('Location permission permanently denied');
      return false;
    }

    log('Location permission granted');
    return true;
  }

  /// Move camera to specific position (public method for external use)
  Future<void> moveToPosition(LatLng position, {double? zoom}) async {
    if (_mapController == null) return;

    try {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(position, zoom ?? _defaultZoom),
      );
    } catch (e) {
      log('Error moving camera to position: $e');
    }
  }

  @override
  Future<void> close() {
    _positionSubscription?.cancel();
    _mapController?.dispose();
    return super.close();
  }
}