// Web-specific implementation
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

void registerWebView(String viewId) {
  // Register the platform view for web with local 3D model
  ui_web.platformViewRegistry.registerViewFactory(viewId, (int viewId) {
    final iframe = html.IFrameElement()
      ..src = 'model_viewer.html'
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100%';
    return iframe;
  });
}
