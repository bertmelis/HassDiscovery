#!/bin/bash
set -euo pipefail

# Setup script for testing dependencies (Unity framework and ArduinoJson)

UNITY_DIR="test/unity"
ARDUINO_JSON_DIR="src/ArduinoJson"
UNITY_VERSION="2.6.0"
ARDUINO_JSON_VERSION="v7.0.4"

echo "Setting up testing dependencies..."

# Ensure required commands are available for dependency download
required_commands=(curl)
missing_commands=()
for cmd in "${required_commands[@]}"; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        missing_commands+=("$cmd")
    fi
done
if [ ${#missing_commands[@]} -ne 0 ]; then
    echo "✗ Missing required command(s): ${missing_commands[*]}"
    echo "Install the missing command(s) and rerun ./setup_test.sh"
    exit 1
fi

# Create directory structure
mkdir -p "$UNITY_DIR/src"
mkdir -p "$ARDUINO_JSON_DIR"

# Download Unity framework
echo "Downloading Unity framework v${UNITY_VERSION}..."

UNITY_H="https://raw.githubusercontent.com/ThrowTheSwitch/Unity/v${UNITY_VERSION}/src/unity.h"
UNITY_C="https://raw.githubusercontent.com/ThrowTheSwitch/Unity/v${UNITY_VERSION}/src/unity.c"
UNITY_INT_H="https://raw.githubusercontent.com/ThrowTheSwitch/Unity/v${UNITY_VERSION}/src/unity_internals.h"

curl -o "$UNITY_DIR/src/unity.h" "$UNITY_H"
curl -o "$UNITY_DIR/src/unity.c" "$UNITY_C"
curl -o "$UNITY_DIR/src/unity_internals.h" "$UNITY_INT_H"

if [ -f "$UNITY_DIR/src/unity.h" ] && [ -f "$UNITY_DIR/src/unity.c" ] && [ -f "$UNITY_DIR/src/unity_internals.h" ]; then
    echo "✓ Unity framework installed successfully!"
else
    echo "✗ Failed to download Unity framework"
    exit 1
fi

# Download ArduinoJson
echo "Downloading ArduinoJson ${ARDUINO_JSON_VERSION}..."

ARDUINO_JSON_URL="https://github.com/bblanchon/ArduinoJson/releases/download/${ARDUINO_JSON_VERSION}/ArduinoJson-${ARDUINO_JSON_VERSION}.h"

curl -L -o "$ARDUINO_JSON_DIR/ArduinoJson.h" "$ARDUINO_JSON_URL"

if [ -f "$ARDUINO_JSON_DIR/ArduinoJson.h" ] && [ -s "$ARDUINO_JSON_DIR/ArduinoJson.h" ] && ! grep -q "404" "$ARDUINO_JSON_DIR/ArduinoJson.h"; then
    echo "✓ ArduinoJson installed successfully!"
else
    echo "✗ Failed to download ArduinoJson"
    rm -f "$ARDUINO_JSON_DIR/ArduinoJson.h"
    exit 1
fi

echo ""
echo "All dependencies installed successfully!"
echo "  Unity:      $UNITY_DIR/src/"
echo "  ArduinoJson: $ARDUINO_JSON_DIR/"


