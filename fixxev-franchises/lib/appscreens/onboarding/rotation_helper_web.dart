// Web helper to control 3D model rotation
import 'dart:html' as html;

void rotate3DModelWeb(int page) {
  try {
    // Find the iframe containing the 3D model
    final iframes = html.document.querySelectorAll('iframe');
    for (var element in iframes) {
      if (element is html.IFrameElement) {
        // Send message to iframe
        element.contentWindow?.postMessage({'page': page}, '*');
      }
    }
  } catch (e) {
    // Silently handle errors
  }
}
