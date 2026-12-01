class MapZoomHelper {
  static const double minScale = 1.0;
  static const double maxScale = 4.5;
  static const double zoomStepFactor = 1.4;
  static const double doubleTapZoomScale = 2.2;

  static double clampScale(double scale) {
    if (scale < minScale) return minScale;
    if (scale > maxScale) return maxScale;
    return scale;
  }

  static double zoomIn(double currentScale) {
    return clampScale(currentScale * zoomStepFactor);
  }

  static double zoomOut(double currentScale) {
    return clampScale(currentScale / zoomStepFactor);
  }

  static double toggleDoubleTapScale(double currentScale) {
    return currentScale > 1.2 ? minScale : doubleTapZoomScale;
  }
}
