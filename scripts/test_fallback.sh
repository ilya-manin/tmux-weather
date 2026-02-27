#!/usr/bin/env bash

# Script to manually test weather.sh functions

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$CURRENT_DIR/helpers.sh"

# Import weather.sh functions (without running main)
source <(sed '/^main$/,$d' "$CURRENT_DIR/weather.sh")

echo "========================================="
echo "MANUAL FALLBACK FUNCTIONS TEST"
echo "========================================="
echo ""

# Test get_weather_icon function
echo "[TEST] OWM icon mapping → Emoji"
for code in "01d" "02d" "03d" "04d" "09d" "10d" "11d" "13d" "50d"; do
    icon=$(get_weather_icon "$code")
    echo "  $code → $icon"
done
echo ""

# Test wttr.in response validation
echo "[TEST] wttr.in response validation"
echo "  → Testing valid response..."
test_valid="⛅️  +15°C"
if [[ ! "$test_valid" =~ "Unknown" ]] && [[ ! "$test_valid" =~ "<" ]]; then
    echo "    ✓ '$test_valid' - Valid"
else
    echo "    ✗ Incorrectly rejected"
fi

echo "  → Testing error response..."
test_invalid="Unknown location"
if [[ "$test_invalid" =~ "Unknown" ]] || [[ "$test_invalid" =~ "<" ]]; then
    echo "    ✓ '$test_invalid' - Correctly rejected"
else
    echo "    ✗ Incorrectly accepted"
fi

echo "  → Testing HTML response..."
test_html="<html><body>Error</body></html>"
if [[ "$test_html" =~ "Unknown" ]] || [[ "$test_html" =~ "<" ]]; then
    echo "    ✓ HTML correctly rejected"
else
    echo "    ✗ HTML incorrectly accepted"
fi

echo ""

# Test OpenWeatherMap response formatting
echo "[TEST] OpenWeatherMap response formatting"
mock_response='{"main":{"temp":15.5},"weather":[{"icon":"02d"}]}'
formatted=$(format_openweathermap_response "$mock_response" "metric")
if [ $? -eq 0 ]; then
    echo "  ✓ Response formatted: $formatted"
else
    echo "  ✗ Failed to format response"
fi

echo ""

# Test IP-based location detection
echo "[TEST] IP-based location detection"
ip_response=$(curl -s --max-time 5 "https://ipapi.co/json/" 2>/dev/null)
if [ -n "$ip_response" ]; then
    lat=$(echo "$ip_response" | jq -r '.latitude // empty' 2>/dev/null)
    lon=$(echo "$ip_response" | jq -r '.longitude // empty' 2>/dev/null)
    city=$(echo "$ip_response" | jq -r '.city // empty' 2>/dev/null)
    country=$(echo "$ip_response" | jq -r '.country_name // empty' 2>/dev/null)
    
    if [ -n "$lat" ] && [ -n "$lon" ]; then
        echo "  ✓ Location: $city, $country"
        echo "  ✓ Coordinates: lat=$lat, lon=$lon"
    else
        echo "  ✗ Failed to extract coordinates"
    fi
else
    echo "  ✗ ipapi.co did not respond"
fi

echo ""
echo "========================================="
echo "TESTS COMPLETED"
echo "========================================="
