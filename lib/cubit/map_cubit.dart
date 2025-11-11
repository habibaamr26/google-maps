// map_cubit.dart
import 'dart:async';
import 'dart:developer';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'map_states.dart';

class MapCubit extends Cubit<MapState> {
  MapCubit() : super(MapInitial());

  LatLng? _currentPosition;
  LatLng? get currentPosition => _currentPosition;

  GoogleMapController? _mapController;
  StreamSubscription<Position>? _positionSubscription;
  bool _permissionGranted = false;

  Future<void> initLocation() async {
    try {
      emit(MapLoading());

      final permissionGranted = await _checkAndRequestPermission();
      _permissionGranted = permissionGranted;
      
      if (!permissionGranted) {
        emit(MapError('مطلوب تفعيل صلاحيات الموقع'));
        return;
      }
      await _getCurrentLocation().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('تعذر الحصول على الموقع في الوقت المحدد');
        },
      );
      _startLocationTracking();
      
      emit(MapReady());
    } catch (e) {
      log('Error initializing location: $e');
      emit(MapError('حدث خطأ أثناء جلب الموقع: $e'));
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      log('Fetching initial location...');
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      _updatePosition(position);
    } catch (e) {
      log('Error getting location: $e');
      rethrow;
    }
  }

  void _startLocationTracking() {
    log('Starting location updates...');
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen(
      _updatePosition,
      onError: (error) {
        log('Location stream error: $error');
        emit(MapError('خطأ أثناء تتبع الموقع: $error'));
      },
    );
  }

  void _updatePosition(Position position) {
    _currentPosition = LatLng(position.latitude, position.longitude);
    emit(UserLocationUpdated(_currentPosition!));
    _moveCameraToCurrentPosition();
  }

  Future<void> _moveCameraToCurrentPosition() async {
    if (_mapController == null || _currentPosition == null) return;
    try {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(_currentPosition!, 14),
      );
    } catch (e) {
      log('Error moving camera: $e');
    }
  }

  Future<void> onMapCreated(GoogleMapController controller) async {
    _mapController = controller;
    if (_currentPosition != null) {
      await _moveCameraToCurrentPosition();
    }
  }

  Future<bool> _checkAndRequestPermission() async {
    log('Checking location permission...');
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      log('Location service is disabled');
      Geolocator.openLocationSettings();   
      // Don't automatically open settings, let user decide
      return false;
    }

    // Check current permission status
    LocationPermission permission = await Geolocator.checkPermission();
    log('Current permission status: $permission');

    // If permission is denied forever, we can't request
    if (permission == LocationPermission.deniedForever) {
      log('Location permission permanently denied');
      return false;
    }

    // If permission is denied, request it
    if (permission == LocationPermission.denied) {
      log('Requesting location permission...');
      permission = await Geolocator.requestPermission();
      log('Permission request result: $permission');

      if (permission == LocationPermission.denied) {
        log('Location permission denied by user');
        return false;
      }
    }

    // Check if we have the required permissions
    final granted = permission == LocationPermission.whileInUse || 
                   permission == LocationPermission.always;
    
    log('Location permission granted: $granted');
    return granted;
  }

  @override
  Future<void> close() {
    _positionSubscription?.cancel();
    _mapController?.dispose();
    return super.close();
  }
}