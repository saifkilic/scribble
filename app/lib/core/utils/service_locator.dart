import 'package:get/get.dart';

/// Looks a service up, waiting for `Get.putAsync` registrations to finish.
///
/// Long-lived services (notably [StorageService], which has to touch the
/// filesystem before it can answer) are registered asynchronously at start-up.
/// A route opened in the first frames would otherwise throw "not found", so the
/// UI awaits the service instead of guessing that it is ready.
Future<T> awaitService<T>({
  Duration timeout = const Duration(seconds: 10),
}) async {
  if (Get.isRegistered<T>()) return Get.find<T>();
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    if (Get.isRegistered<T>()) return Get.find<T>();
    await Future<void>.delayed(const Duration(milliseconds: 40));
  }
  throw StateError('$T was not registered within ${timeout.inSeconds}s');
}
