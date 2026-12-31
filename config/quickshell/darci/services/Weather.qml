pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Forecast from open-meteo.com, at most every half an hour. The place is the city of the system time zone until
// another one is chosen in the panel.
Singleton {
    id: root

    readonly property var place: Store.weatherPlace?.name ? Store.weatherPlace : zonePlace
    property var zonePlace: null
    property var now: null      // { temperature, code, isDay, wind, humidity, rain, feels }
    property var days: []       // the same for whole days (16, from today), plus date, sunrise, sunset, amount (mm) and
                                // hours [{ hour, temperature, code, isDay }]
    property var past: ({})     // days before today that were asked for, by date
    property var found: []      // places of the last lookup()
    property string problem: ""
    property real fetchedAt: 0

    // Names of places are found and shown in the language of the dates: "Napoli" is unknown to an English search
    readonly property string language: (Quickshell.env("LC_ALL") || Quickshell.env("LC_TIME") || Quickshell.env("LANG") || "en").slice(0, 2).replace(/^C.*|^PO$/, "en")

    readonly property var kinds: [
        { codes: [0],                              name: "Clear",         icon: "󰖙", night: "󰖔" },
        { codes: [1],                              name: "Mostly clear",  icon: "󰖙", night: "󰖔" },
        { codes: [2],                              name: "Partly cloudy", icon: "󰖕", night: "󰼱" },
        { codes: [3],                              name: "Overcast",      icon: "󰖐" },
        { codes: [45, 48],                         name: "Fog",           icon: "󰖑" },
        { codes: [51, 53, 55, 56, 57],             name: "Drizzle",       icon: "󰖗" },
        { codes: [61, 63, 66, 80, 81],             name: "Rain",          icon: "󰖗" },
        { codes: [65, 67, 82],                     name: "Heavy rain",    icon: "󰖖" },
        { codes: [71, 73, 75, 77, 85, 86],         name: "Snow",          icon: "󰖘" },
        { codes: [95, 96, 99],                     name: "Thunderstorm",  icon: "󰙾" }
    ]

    function kind(code: int): var {
        return kinds.find(k => k.codes.includes(code)) ?? kinds[3];
    }

    function icon(code: int, isDay: bool): string {
        const k = kind(code);
        return isDay ? k.icon : k.night ?? k.icon;
    }

    function refresh(): void {
        if (place && Date.now() - fetchedAt > 1800000)
            forecast.running = true;
    }

    // The weather of a day ("2026-12-31"), null when it is not known (yet)
    function day(date: string): var {
        return days.find(d => d.date === date) ?? past[date] ?? null;
    }
    // Asks for a day that has gone by, with its month around it. Up to three months ago the forecast service
    // knows it, before that the archive
    function want(date: string): void {
        if (!place || day(date) || date >= Format.day(new Date()) || date < "1940-01-01" || history.running)
            return;
        const at = new Date(`${date}T12:00`);
        const ago = (Date.now() - at) / 86400000;
        const yesterday = Format.day(new Date(Date.now() - 86400000));
        const from = Format.day(new Date(at.getFullYear(), at.getMonth(), 1, 12));
        const to = Format.day(new Date(at.getFullYear(), at.getMonth() + 1, 0, 12));
        const recent = ago < 60;
        history.command = ["curl", "-fsSG", "--max-time", "15", "-d", [...where, `start_date=${from}`, `end_date=${to < yesterday ? to : yesterday}`,
            hourly, `daily=${measured}`].join("&"), recent ? "https://api.open-meteo.com/v1/forecast" : "https://archive-api.open-meteo.com/v1/archive"];
        history.running = true;
    }

    // Places with this name, into `found`
    function lookup(city: string): void {
        if (!city.trim()) {
            found = [];
            return;
        }
        finder.running = false;
        finder.command = [...search.base, "-d", "count=6", "--data-urlencode", `name=${city.trim()}`, "https://geocoding-api.open-meteo.com/v1/search"];
        finder.running = true;
    }
    function use(place: var): void {
        Store.weatherPlace = { name: place.name, latitude: place.latitude, longitude: place.longitude };
        found = [];
        problem = "";
    }

    // Looks up a city and keeps it
    function choose(city: string): void {
        if (!city.trim()) {
            Store.weatherPlace = {};
            return;
        }
        search.command = [...search.base, "-d", "count=1", "--data-urlencode", `name=${city.trim()}`, "https://geocoding-api.open-meteo.com/v1/search"];
        search.running = true;
    }

    onPlaceChanged: {
        fetchedAt = 0;
        past = {};
        Qt.callLater(refresh); // later: the command below still holds the old place at this point
    }

    // The bar always shows the weather. Asks again when the answer is older than half an hour (see refresh),
    // and every few minutes as long as there is none (no network yet after the login)
    Timer {
        interval: 180000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        running: true
        command: ["sh", "-c", "awk -F'\\t' -v tz=\"$(timedatectl show -P Timezone)\" '$3 == tz { print $2, $3 }' \"${TZDIR:-/usr/share/zoneinfo}/zone.tab\""]
        stdout: StdioCollector {
            onStreamFinished: {
                // "+5230+01322 Europe/Berlin", degrees and minutes
                const match = text.match(/^([+-])(\d{2})(\d{2})\d*([+-])(\d{3})(\d{2})\d* .*\/(.+)/);
                if (!match)
                    return;
                const degrees = (sign, d, m) => (sign === "-" ? -1 : 1) * (Number(d) + Number(m) / 60);
                root.zonePlace = {
                    name: match[7].replace(/_/g, " "),
                    latitude: degrees(match[1], match[2], match[3]),
                    longitude: degrees(match[4], match[5], match[6])
                };
            }
        }
    }

    Process {
        id: search
        readonly property var base: ["curl", "-fsSG", "--max-time", "10", "-d", `language=${root.language}`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const found = JSON.parse(text).results?.[0];
                    if (found)
                        Store.weatherPlace = { name: found.name, latitude: found.latitude, longitude: found.longitude };
                    root.problem = found ? "" : "No such place";
                } catch (e) {
                    root.problem = "Offline";
                }
            }
        }
    }

    Process {
        id: finder
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.found = (JSON.parse(text).results ?? []).map(r => ({
                        name: r.name, latitude: r.latitude, longitude: r.longitude,
                        area: [r.admin1, r.country].filter(a => a && a !== r.name).join(", ")
                    }));
                } catch (e) {
                    root.found = [];
                }
            }
        }
    }

    readonly property var where: [`latitude=${place?.latitude.toFixed(2)}`, `longitude=${place?.longitude.toFixed(2)}`, "timezone=auto", "wind_speed_unit=ms"]
    readonly property string hourly: "hourly=temperature_2m,weather_code,is_day"
    readonly property string measured: "weather_code,temperature_2m_max,temperature_2m_min,apparent_temperature_max,precipitation_sum,wind_speed_10m_max,relative_humidity_2m_mean,sunrise,sunset"

    Process {
        id: history
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const known = Object.assign({}, root.past);
                    for (const d of root.table(JSON.parse(text)))
                        known[d.date] = d;
                    root.past = known;
                    root.problem = "";
                } catch (e) {
                    root.problem = "Offline";
                }
            }
        }
    }

    Process {
        id: forecast
        command: ["curl", "-fsSG", "--max-time", "10", "-d", [
            ...root.where, "forecast_days=16", root.hourly,
            "current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day",
            `daily=${root.measured},precipitation_probability_max`
        ].join("&"), "https://api.open-meteo.com/v1/forecast"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.read(JSON.parse(text));
                    root.problem = "";
                    root.fetchedAt = Date.now();
                } catch (e) {
                    root.problem = "No forecast";
                }
            }
        }
    }

    function table(answer: var): var {
        const { hourly, daily } = answer;
        return daily.time.map((date, d) => ({
            date,
            temperature: daily.temperature_2m_max[d],
            code: daily.weather_code[d],
            isDay: true,
            wind: daily.wind_speed_10m_max[d],
            humidity: daily.relative_humidity_2m_mean[d],
            rain: daily.precipitation_probability_max?.[d] ?? null,     // only for days to come
            amount: daily.precipitation_sum[d] ?? 0,
            low: daily.temperature_2m_min[d],
            sunrise: daily.sunrise[d]?.slice(11, 16) ?? "",
            sunset: daily.sunset[d]?.slice(11, 16) ?? "",
            feels: daily.apparent_temperature_max[d],
            hours: hourly.time.map((t, i) => ({ t, i })).filter(h => h.t.startsWith(date)).map(h => ({
                hour: Number(h.t.slice(11, 13)),
                temperature: hourly.temperature_2m[h.i],
                code: hourly.weather_code[h.i],
                isDay: hourly.is_day[h.i] === 1
            }))
        })).filter(d => d.temperature !== null && d.code !== null);   // the last day may not be complete
    }

    function read(answer: var): void {
        const { current, daily } = answer;
        days = table(answer);
        now = {
            temperature: current.temperature_2m,
            code: current.weather_code,
            isDay: current.is_day === 1,
            wind: current.wind_speed_10m,
            humidity: current.relative_humidity_2m,
            rain: daily.precipitation_probability_max[0],
            feels: current.apparent_temperature
        };
    }
}
