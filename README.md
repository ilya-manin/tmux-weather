# Weather plugin for tmux
[![GitHub](https://img.shields.io/github/license/xamut/tmux-weather)](https://opensource.org/licenses/MIT)

Shows weather in the status line with automatic fallback between providers.

**Primary provider:** [wttr.in](https://wttr.in)  
**Fallback provider:** [OpenWeatherMap](https://openweathermap.org/) (when wttr.in is unavailable)

![tmux-weather](./assets/tmux-preview.png)

## Installation
### Requirements
* curl
* sed
* jq (required for OpenWeatherMap fallback)

### With Tmux Plugin Manager
Add the plugin in `.tmux.conf`:
```
set -g @plugin 'xamut/tmux-weather'
```
Press `prefix + I` to fetch the plugin and source it. Done.

### Manual
Clone the repo somewhere. Add `run-shell` in the end of `.tmux.conf`:

```
run-shell PATH_TO_REPO/tmux-weather.tmux
```
NOTE: this line should be placed after `set-option -g status-right ...`.

Press `prefix + :` and type `source-file ~/.tmux.conf`. Done.

## Usage
Add `#{weather}` somewhere in the right status line:
```
set-option -g status-right "#{weather}"
```
then you will see the current weather in the status line: `⛅️ -1°C`

## Customization
The plugin could be customized with:
* `set-option -g @tmux-weather-interval 15` - Set up the update interval in minutes, by default it is 15 minutes.
* `set-option -g @tmux-weather-location "Tomsk"` - Set up your location, by default you will get the weather for your current location based on your IP address.
* `set-option -g @tmux-weather-format "%c+%t+%w"` - Set up a representation, by default it is 1, for more options go to [https://github.com/chubin/wttr.in#one-line-output](https://github.com/chubin/wttr.in#one-line-output)
  * **Note:** Custom formats only work with wttr.in. When using OpenWeatherMap fallback, a basic format (emoji + temperature) is displayed.
* `set-option -g @tmux-weather-units" "m"` - Set up weather units (u - for USCS, m - for metric system), by default used metric units.

## OpenWeatherMap Fallback

When wttr.in is unavailable, the plugin automatically switches to OpenWeatherMap as a fallback provider.

### Setup OpenWeatherMap API Key

1. **Get a free API key:**
   - Sign up at [https://openweathermap.org/api](https://openweathermap.org/api)
   - Navigate to your account page and find the "API keys" tab
   - Copy your API key

2. **Configure the API key:**
   Add this line to your `~/.bashrc`, `~/.zshrc`, or shell config file:
   ```bash
   export OPENWEATHERMAP_API_KEY="your_api_key_here"
   ```

3. **Reload your shell:**
   ```bash
   source ~/.bashrc  # or ~/.zshrc
   ```

### How Fallback Works

1. **Primary:** Plugin tries to fetch weather from wttr.in (no API key needed)
2. **Fallback:** If wttr.in fails or times out, plugin switches to OpenWeatherMap
3. **Location detection:**
   - If `@tmux-weather-location` is set: Uses OpenWeatherMap Geocoding API to convert city name to coordinates
   - If not set: Automatically detects location based on your IP address (via ipapi.co)

### Dependencies

| Tool | Required For | Install Command |
|------|-------------|-----------------|
| `curl` | Both providers | Usually pre-installed |
| `sed` | Both providers | Usually pre-installed |
| `jq` | OpenWeatherMap fallback | `sudo apt install jq` (Debian/Ubuntu)<br>`brew install jq` (macOS)<br>`sudo yum install jq` (RHEL/CentOS) |

**Note:** The plugin will work with wttr.in only if `jq` is not installed. OpenWeatherMap fallback requires `jq` for JSON parsing.

## Other plugins
* [tmux-network-bandwidth](https://github.com/xamut/tmux-network-bandwidth)
* [tmux-spotify](https://github.com/xamut/tmux-spotify)

## License
tmux-weather plugin is released under the [MIT License](https://opensource.org/licenses/MIT).
