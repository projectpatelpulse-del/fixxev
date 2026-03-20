class UrlFixer {
  static String getImageUrl(String? url) {
    if (url == null || url.isEmpty) {
      return 'https://images.unsplash.com/photo-1593941707882-a5bba14938c7?auto=format&fit=crop&w=500&q=80';
    }

    // If it starts with http, it's already an absolute URL
    if (url.startsWith('http')) {
      // If it contains localhost but we are on render, fix it
      if (url.contains('localhost')) {
        return url.replaceFirst(
          RegExp(r'http://localhost:\d+/'),
          'https://fixxev-api.onrender.com/',
        );
      }
      return url;
    }

    // If it starts with uploads/, prepend the base URL
    if (url.startsWith('uploads/')) {
      return 'https://fixxev-api.onrender.com/$url';
    }

    // Default catch-all for relative paths
    if (!url.startsWith('/')) {
      return 'https://fixxev-api.onrender.com/$url';
    }

    return 'https://fixxev-api.onrender.com$url';
  }
}
