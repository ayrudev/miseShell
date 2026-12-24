pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// from open-meteo.com, it only gets the city you chose and doesn't need an account
Singleton {
  id: root

  property alias city: settings.city // empty until you choose one
  property bool failed: false
  property double updatedAt: 0

  property var now: null // { temperature, feelsLike, humidity, wind, icon, text }
  property var days: [] // today first: { date, low, high, rain, icon }

  property var results: [] // cities: { name, region, latitude, longitude }
  property bool searching: false
  property string searchMessage: ""

  // like "10°, cloudy". empty when it's too old to be true
  function summary(date) {
    return now && date.getTime() - updatedAt < 2 * 60 * 60 * 1000 ? `${now.temperature}°, ${now.text.toLowerCase()}` : "";
  }

  // called when something shows it, so it doesn't ask for anything in the background
  function refresh() {
    if (city && !fetcher.running && Date.now() - updatedAt > 30 * 60 * 1000) {
      failed = false;
      fetcher.running = true;
    }
  }

  function search(text) {
    results = [];
    searchMessage = "";
    searching = true;
    finder.exec(["curl", "-sfG", "--max-time", "10", "https://geocoding-api.open-meteo.com/v1/search", "-d", "count=6", "--data-urlencode", `name=${text}`]);
  }

  function choose(result) {
    settings.city = result.name;
    settings.latitude = result.latitude;
    settings.longitude = result.longitude;
    settingsFile.writeAdapter();

    now = null;
    days = [];
    updatedAt = 0;
    fetcher.running = false; // it could still be asking for the old one
    refresh();
  }

  function forget() {
    results = [];
    searchMessage = "";
  }

  // the numbers are wmo codes: https://open-meteo.com/en/docs
  function iconOf(code, day = true) {
    if (code <= 1) {
      return day ? "sun" : "moon";
    }

    if (code === 2) {
      return day ? "cloud-sun" : "cloud-moon";
    }

    if (code === 3) {
      return "cloud";
    }

    if (code <= 48) {
      return "cloud-fog";
    }

    if (code >= 95) {
      return "cloud-lightning";
    }

    return (code >= 71 && code <= 77) || code === 85 || code === 86 ? "cloud-snow" : "cloud-rain";
  }

  function textOf(code) {
    const names = [[0, "Clear"], [1, "Mostly clear"], [2, "Partly cloudy"], [3, "Cloudy"], [48, "Fog"], [57, "Drizzle"], [67, "Rain"], [77, "Snow"], [82, "Showers"], [86, "Snow showers"], [99, "Thunderstorm"]];
    return names.find(name => code <= name[0])?.[1] ?? "";
  }

  function read(text) {
    const answer = JSON.parse(text);
    const current = answer.current;
    const daily = answer.daily;

    now = {
      temperature: Math.round(current.temperature_2m),
      feelsLike: Math.round(current.apparent_temperature),
      humidity: Math.round(current.relative_humidity_2m),
      wind: Math.round(current.wind_speed_10m),
      icon: iconOf(current.weather_code, current.is_day === 1),
      text: textOf(current.weather_code)
    };
    days = daily.time.map((day, i) => ({
          date: new Date(`${day}T12:00`), // without a time it's midnight in london
          low: Math.round(daily.temperature_2m_min[i]),
          high: Math.round(daily.temperature_2m_max[i]),
          rain: daily.precipitation_probability_max[i] ?? 0,
          icon: iconOf(daily.weather_code[i])
        }));
    updatedAt = Date.now();
  }

  Process {
    id: fetcher

    command: ["curl", "-sfG", "--max-time", "10", "https://api.open-meteo.com/v1/forecast", "-d", `latitude=${settings.latitude}`, "-d", `longitude=${settings.longitude}`, "-d", "current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day", "-d", "daily=weather_code,temperature_2m_min,temperature_2m_max,precipitation_probability_max", "-d", "timezone=auto", "-d", "forecast_days=5"]
    stdout: StdioCollector {
      onStreamFinished: {
        if (text) {
          root.read(text);
        }
      }
    }
    onExited: exitCode => root.failed = exitCode !== 0
  }

  Process {
    id: finder

    stdout: StdioCollector {
      onStreamFinished: {
        root.results = (JSON.parse(text || "{}").results ?? []).map(result => ({
              name: result.name,
              region: [result.admin1, result.country].filter(part => part && part !== result.name).join(", "),
              latitude: result.latitude,
              longitude: result.longitude
            }));
        root.searchMessage = !text ? "Couldn't search" : root.results.length === 0 ? "No city found" : "";
        root.searching = false;
      }
    }
  }

  FileView {
    id: settingsFile

    path: Quickshell.statePath("weather.json")
    blockLoading: true
    printErrors: false // it doesn't exist until you choose a city

    JsonAdapter {
      id: settings
      property string city: ""
      property real latitude: 0
      property real longitude: 0
    }
  }
}
