import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_app/cubit/map_cubit.dart';
import 'package:google_maps_app/cubit/map_states.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';


class MapScreen extends StatelessWidget {
  const MapScreen({Key? key}) : super(key: key);

  static const CameraPosition _initialPosition = CameraPosition(
    target: LatLng(30.0757749, 31.2820009),
    zoom: 14.4746,
  );

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => MapCubit()..initLocation(),
      child: const _MapView(),
    );
  }
}

class _MapView extends StatelessWidget {
  const _MapView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<MapCubit, MapState>(
        listener: (context, state) {
          if (state is MapError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is MapInitial || state is MapLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          return const SafeArea(
            child: _GoogleMapWidget(),
          );
        },
      ),
    );
  }
}

class _GoogleMapWidget extends StatelessWidget {
  const _GoogleMapWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final mapCubit = context.read<MapCubit>();

    return GoogleMap(
      trafficEnabled: true,
      myLocationButtonEnabled: true,
      myLocationEnabled: true,
      mapType: MapType.normal,
      initialCameraPosition: MapScreen._initialPosition,
      onMapCreated: mapCubit.onMapCreated,
      markers: _buildMarkers(mapCubit.currentPosition),
    );
  }

  Set<Marker> _buildMarkers(LatLng? currentPosition) {
    if (currentPosition == null) return {};

    return {
      Marker(
        markerId: const MarkerId('current_location'),
        position: currentPosition,
        infoWindow: const InfoWindow(
          title: 'موقعك الحالي',
          snippet: 'أنت هنا',
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          BitmapDescriptor.hueOrange,
        ),
      ),
    };
  }
}