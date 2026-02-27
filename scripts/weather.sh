#!/usr/bin/env bash

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$CURRENT_DIR/helpers.sh"

# Primary provider: wttr.in
get_weather_wttr() {
  local location=$(get_tmux_option "@tmux-weather-location")
  local format=$(get_tmux_option "@tmux-weather-format" 1)
  local units=$(get_tmux_option "@tmux-weather-units" "m")

  if [ "$units" != "m" ] && [ "$units" != "u" ]; then
    units="m"
  fi

  local result=$(curl -s --max-time 30 "https://wttr.in/$location?$units&format=$format" 2>/dev/null)

  # Validate response (wttr.in returns "Unknown location" or HTML on errors)
  if [ -n "$result" ] && [[ ! "$result" =~ "Unknown" ]] && [[ ! "$result" =~ "<" ]]; then
    echo "$result" | sed "s/[[:space:]]km/km/g"
    return 0
  fi
  return 1
}

# Fallback provider: OpenWeatherMap
get_weather_openweathermap() {
  local api_key="${OPENWEATHERMAP_API_KEY}"

  if [ -z "$api_key" ]; then
    return 1
  fi

  # Check if jq is installed
  if ! command -v jq &> /dev/null; then
    return 1
  fi

  local location=$(get_tmux_option "@tmux-weather-location")
  local units=$(get_tmux_option "@tmux-weather-units" "m")
  local owm_units="metric"

  if [ "$units" = "u" ]; then
    owm_units="imperial"
  fi

  local lat lon

  if [ -n "$location" ]; then
    # Geocoding: convert city name to coordinates
    local geo_response=$(curl -s --max-time 10 \
      "http://api.openweathermap.org/geo/1.0/direct?q=${location}&limit=1&appid=${api_key}" 2>/dev/null)

    lat=$(echo "$geo_response" | jq -r '.[0].lat // empty' 2>/dev/null)
    lon=$(echo "$geo_response" | jq -r '.[0].lon // empty' 2>/dev/null)
  fi

  # If couldn't get city coordinates, use IP
  if [ -z "$lat" ] || [ -z "$lon" ]; then
    local ip_response=$(curl -s --max-time 5 "https://ipapi.co/json/" 2>/dev/null)
    lat=$(echo "$ip_response" | jq -r '.latitude // empty' 2>/dev/null)
    lon=$(echo "$ip_response" | jq -r '.longitude // empty' 2>/dev/null)
  fi

  if [ -z "$lat" ] || [ -z "$lon" ]; then
    return 1
  fi

  # Get weather
  local weather_response=$(curl -s --max-time 10 \
    "https://api.openweathermap.org/data/2.5/weather?lat=${lat}&lon=${lon}&units=${owm_units}&appid=${api_key}" 2>/dev/null)

  if [ -z "$weather_response" ]; then
    return 1
  fi

  # Format output similar to wttr.in
  format_openweathermap_response "$weather_response" "$owm_units"
}

# Format OpenWeatherMap response
format_openweathermap_response() {
  local response="$1"
  local units="$2"

  local temp=$(echo "$response" | jq -r '.main.temp // empty' 2>/dev/null)
  local icon_code=$(echo "$response" | jq -r '.weather[0].icon // empty' 2>/dev/null)

  if [ -z "$temp" ]; then
    return 1
  fi

  # Convert icon code to emoji
  local icon=$(get_weather_icon "$icon_code")

  # Format temperature
  local temp_unit="°C"
  if [ "$units" = "imperial" ]; then
    temp_unit="°F"
  fi

  # Round temperature
  temp=$(LC_NUMERIC=C printf "%.0f" "$temp" 2>/dev/null || echo "${temp%.*}")

  echo "${icon} ${temp}${temp_unit}"
  return 0
}

# Convert OpenWeatherMap icon code to emoji
get_weather_icon() {
  local code="$1"
  case "$code" in
    01d|01n) echo "☀️" ;;      # clear sky
    02d|02n) echo "⛅" ;;      # few clouds
    03d|03n) echo "☁️" ;;      # scattered clouds
    04d|04n) echo "☁️" ;;      # broken clouds
    09d|09n) echo "🌧️" ;;     # shower rain
    10d|10n) echo "🌦️" ;;     # rain
    11d|11n) echo "⛈️" ;;      # thunderstorm
    13d|13n) echo "❄️" ;;      # snow
    50d|50n) echo "🌫️" ;;     # mist
    *) echo "🌡️" ;;           # default
  esac
}

# Main function with fallback
get_weather() {
  local result

  # Try wttr.in first
  result=$(get_weather_wttr)
  if [ $? -eq 0 ] && [ -n "$result" ]; then
    echo "$result"
    return 0
  fi

  # Fallback to OpenWeatherMap
  result=$(get_weather_openweathermap)
  if [ $? -eq 0 ] && [ -n "$result" ]; then
    echo "$result"
    return 0
  fi

  # Return empty if both fail
  return 1
}

main() {
  local update_interval=$((60 * $(get_tmux_option "@tmux-weather-interval" 15)))
  local current_time=$(date "+%s")
  local previous_update=$(get_tmux_option "@weather-previous-update-time")
  local delta=$((current_time - previous_update))

  if [ -z "$previous_update" ] || [ $delta -ge $update_interval ]; then
    local value=$(get_weather)
    if [ $? -eq 0 ] && [ -n "$value" ]; then
      $(set_tmux_option "@weather-previous-update-time" "$current_time")
      $(set_tmux_option "@weather-previous-value" "$value")
    fi
  fi

  echo -n $(get_tmux_option "@weather-previous-value")
}

main
