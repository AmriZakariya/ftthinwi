import 'package:telcabo/demo/demo_mode.dart';

import 'package:location/location.dart';

class ToolsExtra {

  static Future<bool> checkLocationService() async {
    // Demo GPS is simulated: no permission prompt during a demo.
    if (DemoMode.enabled) return true;
    Location location = new Location();

    bool _serviceEnabled;
    PermissionStatus _permissionGranted;
    LocationData _locationData;

    _serviceEnabled = await location.serviceEnabled();
    if (!_serviceEnabled) {
      _serviceEnabled = await location.requestService();
      if (!_serviceEnabled) {
        return false;
      }
    }

    _permissionGranted = await location.hasPermission();
    if (_permissionGranted == PermissionStatus.denied) {
      _permissionGranted = await location.requestPermission();
      if (_permissionGranted != PermissionStatus.granted) {
        return false;
      }
    }
    return true ;
  }
}
