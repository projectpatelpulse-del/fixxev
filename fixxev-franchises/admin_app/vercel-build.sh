#!/bin/bash

# Clone flutter if it doesn't exist
if [ ! -d "flutter" ]; then
  git clone https://github.com/flutter/flutter.git -b stable
fi

# Add flutter to path
export PATH="$PATH:`pwd`/flutter/bin"

# Upgrade flutter
flutter upgrade

# Build for web
flutter build web --release
