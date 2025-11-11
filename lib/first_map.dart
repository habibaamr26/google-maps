import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_app/cubit/map_cubit.dart';
import 'package:google_maps_app/cubit/map_states.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late MapCubit mapCubit;

  @override
  void initState() {
    super.initState();
    mapCubit = MapCubit();
    // Initialize location after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      mapCubit.initLocation();
    });
  }

  @override
  void dispose() {
    mapCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: mapCubit,
      child: const _MapView(),
    );
  }
}

class _MapView extends StatelessWidget {
  const _MapView({super.key});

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
                action: SnackBarAction(
                  label: 'إعادة المحاولة',
                  textColor: Colors.white,
                  onPressed: () {
                    context.read<MapCubit>().initLocation();
                  },
                ),
                duration: const Duration(seconds: 5),
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is MapLoading) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('جاري تحديد موقعك...'),
                ],
              ),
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
  const _GoogleMapWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MapCubit, MapState>(
      builder: (context, state) {
        final mapCubit = context.read<MapCubit>();

        return GoogleMap(
          trafficEnabled: true,
          mapType: MapType.normal,
          myLocationEnabled: true,
          myLocationButtonEnabled: true,
          initialCameraPosition: CameraPosition(
            target: mapCubit.currentPosition ?? const LatLng(30.0757749, 31.2820009),
            zoom: 14.0,
          ),
          onMapCreated: mapCubit.onMapCreated,
          markers: mapCubit.currentPosition == null
              ? {}
              : {
                  Marker(
                    markerId: const MarkerId('current_location'),
                    position: mapCubit.currentPosition!,
                    infoWindow: const InfoWindow(
                      title: 'موقعك الحالي',
                      snippet: 'أنت هنا',
                    ),
                    icon: BitmapDescriptor.defaultMarkerWithHue(
                      BitmapDescriptor.hueOrange,
                    ),
                  ),
                },
        );
      },
    );
  }
}