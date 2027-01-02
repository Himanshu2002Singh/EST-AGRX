const axios = require('axios');

const OPEN_METEO_FORECAST_URL = 'https://api.open-meteo.com/v1/forecast';
const OPEN_METEO_GEOCODE_URL = 'https://geocoding-api.open-meteo.com/v1/search';

const WMO_LABELS = {
  0: 'Clear sky',
  1: 'Mainly clear',
  2: 'Partly cloudy',
  3: 'Overcast',
  45: 'Fog',
  48: 'Rime fog',
  51: 'Light drizzle',
  53: 'Moderate drizzle',
  55: 'Dense drizzle',
  56: 'Freezing drizzle',
  57: 'Heavy freezing drizzle',
  61: 'Slight rain',
  63: 'Moderate rain',
  65: 'Heavy rain',
  66: 'Light freezing rain',
  67: 'Heavy freezing rain',
  71: 'Slight snow',
  73: 'Moderate snow',
  75: 'Heavy snow',
  77: 'Snow grains',
  80: 'Slight rain showers',
  81: 'Moderate rain showers',
  82: 'Violent rain showers',
  85: 'Slight snow showers',
  86: 'Heavy snow showers',
  95: 'Thunderstorm',
  96: 'Thunderstorm with slight hail',
  99: 'Thunderstorm with heavy hail',
};

function labelForWeatherCode(code) {
  return WMO_LABELS[Number(code)] || 'Variable sky';
}

function buildAdvisory({ current, daily }) {
  const today = daily[0] || {};
  const rainNext24h = Number(today.precipitationSumMm || 0);
  const rainProb = Number(today.rainProbabilityPct || 0);
  const rainNext72h = daily
    .slice(0, 3)
    .reduce((sum, d) => sum + Number(d.precipitationSumMm || 0), 0);
  const temp = Number(current.temperatureC || 0);
  const et0 = Number(today.evapotranspirationMm || 0);
  const soilMoisturePct =
    current.soilMoisturePct === null ? null : Number(current.soilMoisturePct);

  let status = 'moderate'; // 'hold' | 'light' | 'moderate' | 'irrigate'
  let headline = 'Moderate Irrigation Needed';
  let reason =
    'Conditions are balanced. Check topsoil moisture before scheduling your next cycle.';

  if (rainNext24h >= 5 || rainProb >= 70) {
    status = 'hold';
    headline = 'Hold Irrigation — Rain Expected';
    reason = `Forecast shows ${rainNext24h.toFixed(1)} mm rainfall (${rainProb}% chance) today. Saving this cycle prevents waterlogging and cuts pump cost.`;
  } else if (soilMoisturePct !== null && soilMoisturePct >= 38) {
    status = 'hold';
    headline = 'Soil Moisture Adequate';
    reason = `Estimated topsoil moisture is ${soilMoisturePct.toFixed(0)}%. Delay watering and re-check tomorrow morning.`;
  } else if (temp >= 34 || et0 >= 5.5 || (soilMoisturePct !== null && soilMoisturePct < 18)) {
    status = 'irrigate';
    headline = 'Irrigate Early Morning or Evening';
    reason = `High crop water demand (Temp ${temp.toFixed(1)}°C, ET₀ ${et0.toFixed(1)} mm/day). Prefer drip/sprinkler during cooler hours to reduce evaporation.`;
  } else if (rainProb >= 40 || rainNext24h >= 2) {
    status = 'light';
    headline = 'Light Irrigation Recommended';
    reason = `Some rainfall (${rainProb}% chance, ${rainNext24h.toFixed(1)} mm) is possible today. Use a shorter cycle only if leaves look dry.`;
  }

  let waterloggingLevel = 'low'; // 'low' | 'moderate' | 'high'
  let waterloggingAdvice =
    'Low rainfall over the next 72 hours. Normal drainage capacity is sufficient.';
  if (rainNext72h >= 45 || (rainNext24h >= 25 && (soilMoisturePct || 0) >= 35)) {
    waterloggingLevel = 'high';
    waterloggingAdvice = `Heavy rain expected (${rainNext72h.toFixed(1)} mm in 72h). Clear drainage channels, stop irrigation immediately, and avoid fertiliser application.`;
  } else if (rainNext72h >= 20 || (rainNext24h >= 12 && (soilMoisturePct || 0) >= 30)) {
    waterloggingLevel = 'moderate';
    waterloggingAdvice = `Moderate rain accumulation (${rainNext72h.toFixed(1)} mm in 72h). Keep bund outlets open in low-lying corners of the field.`;
  }

  return {
    status,
    headline,
    reason,
    waterloggingRisk: {
      level: waterloggingLevel,
      rainNext24hMm: Number(rainNext24h.toFixed(1)),
      rainNext72hMm: Number(rainNext72h.toFixed(1)),
      advice: waterloggingAdvice,
    },
  };
}

/**
 * Fetches live weather, soil moisture/temp estimates, ET₀, and 7-day forecast
 * from Open-Meteo (100% free, global, no API key required).
 */
async function fetchWeatherForecast({ lat, lng, label = '' }) {
  const latitude = Number(lat);
  const longitude = Number(lng);
  if (
    !Number.isFinite(latitude) ||
    !Number.isFinite(longitude) ||
    latitude < -90 ||
    latitude > 90 ||
    longitude < -180 ||
    longitude > 180
  ) {
    const err = new Error('Valid latitude and longitude are required.');
    err.statusCode = 400;
    throw err;
  }

  const response = await axios.get(OPEN_METEO_FORECAST_URL, {
    timeout: 12000,
    params: {
      latitude: latitude.toFixed(4),
      longitude: longitude.toFixed(4),
      timezone: 'auto',
      forecast_days: 7,
      current: [
        'temperature_2m',
        'relative_humidity_2m',
        'apparent_temperature',
        'precipitation',
        'weather_code',
        'wind_speed_10m',
        'cloud_cover',
      ].join(','),
      hourly: ['soil_moisture_0_to_1cm', 'soil_temperature_0cm'].join(','),
      daily: [
        'weather_code',
        'temperature_2m_max',
        'temperature_2m_min',
        'precipitation_sum',
        'precipitation_probability_max',
        'et0_fao_evapotranspiration',
        'wind_speed_10m_max',
      ].join(','),
    },
  });

  const data = response.data || {};
  const cur = data.current || {};
  const hourly = data.hourly || {};
  const dailyRaw = data.daily || {};

  // Match the first non-null soil estimate nearest to current hour
  const soilMoistureSeries = Array.isArray(hourly.soil_moisture_0_to_1cm)
    ? hourly.soil_moisture_0_to_1cm
    : [];
  const soilTempSeries = Array.isArray(hourly.soil_temperature_0cm)
    ? hourly.soil_temperature_0cm
    : [];
  const hourlyTimes = Array.isArray(hourly.time) ? hourly.time : [];
  let hourIdx = 0;
  if (cur.time && hourlyTimes.length > 0) {
    const curHour = String(cur.time).slice(0, 13);
    const found = hourlyTimes.findIndex((t) => String(t).startsWith(curHour));
    if (found >= 0) hourIdx = found;
  }

  const rawSoilMoisture = soilMoistureSeries[hourIdx];
  const soilMoisturePct =
    rawSoilMoisture !== undefined && rawSoilMoisture !== null
      ? Number((Number(rawSoilMoisture) * 100).toFixed(1))
      : null;
  const rawSoilTemp = soilTempSeries[hourIdx];
  const soilTempC =
    rawSoilTemp !== undefined && rawSoilTemp !== null
      ? Number(Number(rawSoilTemp).toFixed(1))
      : null;

  const current = {
    time: cur.time || new Date().toISOString(),
    temperatureC: Number(cur.temperature_2m ?? 0),
    feelsLikeC: Number(cur.apparent_temperature ?? cur.temperature_2m ?? 0),
    humidityPct: Number(cur.relative_humidity_2m ?? 0),
    precipitationMm: Number(cur.precipitation ?? 0),
    windSpeedKmh: Number(cur.wind_speed_10m ?? 0),
    cloudCoverPct: Number(cur.cloud_cover ?? 0),
    weatherCode: Number(cur.weather_code ?? 0),
    condition: labelForWeatherCode(cur.weather_code),
    soilMoisturePct,
    soilTempC,
  };

  const dates = Array.isArray(dailyRaw.time) ? dailyRaw.time : [];
  const daily = dates.map((date, idx) => ({
    date,
    weatherCode: Number(dailyRaw.weather_code?.[idx] ?? 0),
    condition: labelForWeatherCode(dailyRaw.weather_code?.[idx]),
    tempMaxC: Number(dailyRaw.temperature_2m_max?.[idx] ?? 0),
    tempMinC: Number(dailyRaw.temperature_2m_min?.[idx] ?? 0),
    precipitationSumMm: Number(dailyRaw.precipitation_sum?.[idx] ?? 0),
    rainProbabilityPct: Number(dailyRaw.precipitation_probability_max?.[idx] ?? 0),
    evapotranspirationMm: Number(dailyRaw.et0_fao_evapotranspiration?.[idx] ?? 0),
    windSpeedMaxKmh: Number(dailyRaw.wind_speed_10m_max?.[idx] ?? 0),
  }));

  const advisory = buildAdvisory({ current, daily });

  return {
    source: 'Open-Meteo (Global Weather & Soil Model)',
    location: {
      lat: Number(latitude.toFixed(4)),
      lng: Number(longitude.toFixed(4)),
      label: label || `${latitude.toFixed(3)}, ${longitude.toFixed(3)}`,
      timezone: data.timezone || 'UTC',
    },
    current,
    daily,
    advisory,
  };
}

/**
 * Global city/region search using Open-Meteo Geocoding API (no API key needed).
 */
async function searchLocations(query) {
  const clean = String(query || '').trim();
  if (clean.length < 2) return [];

  const response = await axios.get(OPEN_METEO_GEOCODE_URL, {
    timeout: 8000,
    params: {
      name: clean,
      count: 6,
      language: 'en',
      format: 'json',
    },
  });

  const results = Array.isArray(response.data?.results)
    ? response.data.results
    : [];

  return results.map((item) => ({
    name: item.name,
    admin1: item.admin1 || '',
    country: item.country || '',
    countryCode: item.country_code || '',
    lat: Number(item.latitude),
    lng: Number(item.longitude),
  }));
}

module.exports = {
  fetchWeatherForecast,
  searchLocations,
};
