/// Operating-system photo library permission states handled by Pixora.
enum PhotoPermissionState {
  notDetermined,
  authorized,
  limited,
  denied,
  permanentlyDenied;

  bool get hasAccess =>
      this == PhotoPermissionState.authorized ||
      this == PhotoPermissionState.limited;
}
