#!/usr/bin/env bash

echo "========================================="
echo "COMPLETE TEST - tmux-weather"
echo "========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "📋 Prerequisites:"
echo ""

# Check dependencies
deps_ok=true

if command -v curl &> /dev/null; then
    echo -e "  ${GREEN}✓${NC} curl installed"
else
    echo -e "  ${RED}✗${NC} curl NOT installed"
    deps_ok=false
fi

if command -v sed &> /dev/null; then
    echo -e "  ${GREEN}✓${NC} sed installed"
else
    echo -e "  ${RED}✗${NC} sed NOT installed"
    deps_ok=false
fi

if command -v jq &> /dev/null; then
    echo -e "  ${GREEN}✓${NC} jq installed"
else
    echo -e "  ${YELLOW}⚠${NC} jq NOT installed (OpenWeatherMap fallback won't work)"
fi

echo ""

if [ "$deps_ok" = false ]; then
    echo -e "${RED}ERROR: Required dependencies missing!${NC}"
    exit 1
fi

# wttr.in status
echo "🌐 Provider status:"
echo ""

echo -n "  wttr.in: "
wttr_test=$(curl -s --max-time 5 "https://wttr.in/?format=1" 2>/dev/null)
if [ $? -eq 0 ] && [ -n "$wttr_test" ] && [[ ! "$wttr_test" =~ "Unknown" ]]; then
    echo -e "${GREEN}✓ Online${NC} - Response: $wttr_test"
    wttr_status="ok"
else
    echo -e "${RED}✗ Offline or timeout${NC}"
    wttr_status="fail"
fi

echo -n "  OpenWeatherMap: "
if [ -z "$OPENWEATHERMAP_API_KEY" ]; then
    echo -e "${YELLOW}⚠ API key not configured${NC}"
    owm_status="no_key"
elif ! command -v jq &> /dev/null; then
    echo -e "${YELLOW}⚠ jq not installed${NC}"
    owm_status="no_jq"
else
    # Test with Florianópolis coordinates
    owm_test=$(curl -s --max-time 10 \
        "https://api.openweathermap.org/data/2.5/weather?lat=-27.6145&lon=-48.5012&units=metric&appid=${OPENWEATHERMAP_API_KEY}" 2>/dev/null)
    
    temp=$(echo "$owm_test" | jq -r '.main.temp // empty' 2>/dev/null)
    
    if [ -n "$temp" ]; then
        echo -e "${GREEN}✓ Online${NC} - Response: ${temp}°C"
        owm_status="ok"
    else
        echo -e "${RED}✗ API error${NC}"
        owm_status="api_error"
    fi
fi

echo ""
echo "🔧 Test scenarios:"
echo ""

# Scenario 1
if [ "$wttr_status" = "ok" ]; then
    echo -e "  ${GREEN}SCENARIO 1:${NC} wttr.in working → Should use wttr.in"
elif [ "$owm_status" = "ok" ]; then
    echo -e "  ${YELLOW}SCENARIO 2:${NC} wttr.in offline, OpenWeatherMap ok → Should use fallback"
elif [ "$owm_status" = "no_key" ]; then
    echo -e "  ${RED}SCENARIO 3:${NC} wttr.in offline, no API key → NO WEATHER"
    echo -e "    ${YELLOW}→${NC} Configure OPENWEATHERMAP_API_KEY to enable fallback"
else
    echo -e "  ${RED}SCENARIO 4:${NC} Both offline → NO WEATHER"
fi

echo ""
echo "🚀 Running weather.sh..."
echo ""

# Execute script
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
result=$(bash "$CURRENT_DIR/weather.sh" 2>&1)

if [ -n "$result" ]; then
    echo -e "  ${GREEN}✓ Result:${NC} $result"
    
    # Check which provider was used
    if [[ "$result" =~ [0-9]+°[CF] ]]; then
        echo -e "  ${GREEN}→${NC} Format detected: temperature found"
    fi
else
    echo -e "  ${YELLOW}⚠${NC} No result"
    echo -e "    ${YELLOW}→${NC} May be first run (empty cache)"
    echo -e "    ${YELLOW}→${NC} Run again: bash $CURRENT_DIR/weather.sh"
fi

echo ""
echo "========================================="
echo "TEST COMPLETED"
echo "========================================="
echo ""

if [ "$wttr_status" = "fail" ] && [ "$owm_status" != "ok" ]; then
    echo -e "${YELLOW}💡 TIP:${NC} To enable OpenWeatherMap fallback:"
    echo "  1. Create free account at: https://openweathermap.org/api"
    echo "  2. Configure the API key:"
    echo "     export OPENWEATHERMAP_API_KEY=\"your_key_here\""
    echo "  3. Run this test again"
fi

echo ""
