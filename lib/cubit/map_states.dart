

import 'package:google_maps_flutter/google_maps_flutter.dart';

abstract class MapState {}

class MapInitial extends MapState {}

class UserLocationState extends MapState {
  final LatLng position;

  UserLocationState(this.position);
}

class MapLoading extends MapState {}


class MapError extends MapState {
  final String message;

  MapError(this.message);
}

class PermissionDeniedState extends MapState {}
class MapReady extends MapState {}
class UserLocationUpdated extends MapState {
  final LatLng position;

  UserLocationUpdated(this.position);
}