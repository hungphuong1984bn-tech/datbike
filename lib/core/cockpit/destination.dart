import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

class DestinationController extends Notifier<LatLng?> {
  @override
  LatLng? build() => null;

  void set(LatLng? value) => state = value;
}

final destinationProvider = NotifierProvider<DestinationController, LatLng?>(DestinationController.new);
