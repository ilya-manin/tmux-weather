#!/usr/bin/env bash

# Test script to validate tmux-weather fallback system

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$CURRENT_DIR/helpers.sh"

echo "========================================="
echo "tmux-weather FALLBACK SYSTEM TEST"
echo "========================================="
echo ""

# Test 1: Check dependencies
echo "[TEST 1] Checking dependencies..."
echo -n "  - curl: "
if command -v curl &> /dev/null; then
    echo "✓ Installed"
else
    echo "✗ NOT INSTALLED"
fi

echo -n "  - sed: "
if command -v sed &> /dev/null; then
    echo "✓ Installed"
else
    echo "✗ NOT INSTALLED"
fi

echo -n "  - jq: "
if command -v jq &> /dev/null; then
    echo "✓ Installed ($(jq --version))"
else
    echo "✗ NOT INSTALLED (OpenWeatherMap fallback won't work)"
fi

echo ""

# Test 2: Check OpenWeatherMap API key
echo "[TEST 2] Checking OpenWeatherMap configuration..."
if [ -z "$OPENWEATHERMAP_API_KEY" ]; then
    echo "  ⚠ OPENWEATHERMAP_API_KEY variable not configured"
    echo "  → OpenWeatherMap fallback won't work"
else
    echo "  ✓ API Key configured: ${OPENWEATHERMAP_API_KEY:0:8}..."
fi

echo ""

# Test 3: Test wttr.in
echo "[TEST 3] Testing wttr.in..."
wttr_result=$(curl -s --max-time 5 "https://wttr.in/?format=1" 2>/dev/null)
if [ $? -eq 0 ] && [ -n "$wttr_result" ]; then
    echo "  ✓ wttr.in responded: $wttr_result"
else
    echo "  ✗ wttr.in did not respond or timeout"
fi

echo ""

# Test 4: Test OpenWeatherMap (if API key available)
if [ -n "$OPENWEATHERMAP_API_KEY" ]; then
    echo "[TEST 4] Testing OpenWeatherMap..."
    
    # Test IP detection
    echo "  → Detecting location via IP..."
    ip_response=$(curl -s --max-time 5 "https://ipapi.co/json/" 2>/dev/null)
    lat=$(echo "$ip_response" | jq -r '.latitude // empty' 2>/dev/null)
    lon=$(echo "$ip_response" | jq -r '.longitude // empty' 2>/dev/null)
    city=$(echo "$ip_response" | jq -r '.city // empty' 2>/dev/null)
    
    if [ -n "$lat" ] && [ -n "$lon" ]; then
        echo "  ✓ Location detected: $city (lat: $lat, lon: $lon)"
        
        # Test OpenWeatherMap API
        echo "  → Testing OpenWeatherMap API..."
        weather_response=$(curl -s --max-time 10 \
            "https://api.openweathermap.org/data/2.5/weather?lat=${lat}&lon=${lon}&units=metric&appid=${OPENWEATHERMAP_API_KEY}" 2>/dev/null)
        
        if [ -n "$weather_response" ]; then
            temp=$(echo "$weather_response" | jq -r '.main.temp // empty' 2>/dev/null)
            desc=$(echo "$weather_response" | jq -r '.weather[0].description // empty' 2>/dev/null)
            
            if [ -n "$temp" ]; then
                echo "  ✓ OpenWeatherMap responded: ${temp}°C, ${desc}"
            else
                echo "  ✗ Invalid API response"
                echo "  → Response: $weather_response"
            fi
        else
            echo "  ✗ OpenWeatherMap did not respond"
        fi
    else
        echo "  ✗ Could not detect location via IP"
    fi
else
    echo "[TEST 4] Skipping OpenWeatherMap test (API key not configured)"
fi

echo ""

# Test 5: Test complete weather.sh script
echo "[TEST 5] Running complete weather.sh..."
weather_output=$(bash "$CURRENT_DIR/weather.sh" 2>&1)
if [ -n "$weather_output" ]; then
    echo "  ✓ Result: $weather_output"
else
    echo "  ⚠ No result (may be empty cache on first run)"
fi

echo ""
echo "========================================="
echo "TESTS COMPLETED"
echo "========================================="
