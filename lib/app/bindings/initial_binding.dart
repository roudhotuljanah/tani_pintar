import 'package:get/get.dart';

import '../../core/services/ml_service.dart';
import '../../presentation/controllers/auth_controller.dart';
import '../../presentation/controllers/detection_controller.dart';
import '../../presentation/controllers/disease_controller.dart';
import '../../presentation/controllers/navigation_controller.dart';
import '../../presentation/controllers/preferences_controller.dart';
import '../../presentation/controllers/scan_camera_controller.dart';

/// Mendaftarkan semua controller satu kali saat aplikasi mulai.
/// Pengganti MultiProvider di main.dart.
class InitialBinding extends Bindings {
  InitialBinding(this.mlService);

  final MLService mlService;

  @override
  void dependencies() {
    // AuthController harus lebih dulu: DetectionController memakainya.
    Get.put(AuthController(), permanent: true);
    Get.put(NavigationController(), permanent: true);
    Get.put(PreferencesController(), permanent: true);
    Get.put(ScanCameraController(), permanent: true);
    Get.put(DiseaseController(), permanent: true);
    Get.put(DetectionController(mlService: mlService), permanent: true);
  }
}
