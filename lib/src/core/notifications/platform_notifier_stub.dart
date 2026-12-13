Future<bool> requestPlatformNotificationPermission() async => false;

bool get isPlatformNotificationGranted => false;

void showPlatformLocalNotification({
  required String title,
  required String body,
  String? tag,
  String? route,
}) {}
