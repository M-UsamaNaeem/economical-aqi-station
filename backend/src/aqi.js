'use strict';

// US EPA AQI breakpoints for PM2.5 (ug/m3) and PM10 (ug/m3)
const PM25_BREAKPOINTS = [
  [0.0, 12.0, 0, 50],
  [12.1, 35.4, 51, 100],
  [35.5, 55.4, 101, 150],
  [55.5, 150.4, 151, 200],
  [150.5, 250.4, 201, 300],
  [250.5, 350.4, 301, 400],
  [350.5, 500.4, 401, 500],
];

const PM10_BREAKPOINTS = [
  [0, 54, 0, 50],
  [55, 154, 51, 100],
  [155, 254, 101, 150],
  [255, 354, 151, 200],
  [355, 424, 201, 300],
  [425, 504, 301, 400],
  [505, 604, 401, 500],
];

function linearSubIndex(concentration, breakpoints) {
  if (typeof concentration !== 'number' || Number.isNaN(concentration) || concentration < 0) {
    return 0;
  }
  const maxBp = breakpoints[breakpoints.length - 1];
  if (concentration >= maxBp[1]) {
    return 500;
  }
  for (const [cLow, cHigh, iLow, iHigh] of breakpoints) {
    if (concentration >= cLow && concentration <= cHigh) {
      return Math.round(((iHigh - iLow) / (cHigh - cLow)) * (concentration - cLow) + iLow);
    }
  }
  // Handle decimal gaps between breakpoints by snapping to nearest band
  for (let i = 0; i < breakpoints.length - 1; i++) {
    if (concentration > breakpoints[i][1] && concentration < breakpoints[i + 1][0]) {
      return breakpoints[i][3];
    }
  }
  return 0;
}

function calculateAqi(pm25, pm10) {
  const subPm25 = linearSubIndex(Number(pm25) || 0, PM25_BREAKPOINTS);
  const subPm10 = linearSubIndex(Number(pm10) || 0, PM10_BREAKPOINTS);
  const aqi = Math.max(subPm25, subPm10);
  const dominant = subPm25 >= subPm10 ? 'PM2.5' : 'PM10';
  return {
    aqi,
    dominant,
    category: getAqiCategory(aqi),
  };
}

function getAqiCategory(aqi) {
  if (aqi <= 50) return 'Good';
  if (aqi <= 100) return 'Moderate';
  if (aqi <= 150) return 'Unhealthy for Sensitive';
  if (aqi <= 200) return 'Unhealthy';
  if (aqi <= 300) return 'Very Unhealthy';
  return 'Hazardous';
}

function classifyVehicleEmission(coPpm, pm25Spike, smokeOpacity) {
  const co = Number(coPpm) || 0;
  const pm = Number(pm25Spike) || 0;
  const opacity = Number(smokeOpacity) || 0;

  if (co >= 9.0 || pm >= 180 || opacity >= 60) {
    return 'Violation';
  }
  if (co >= 4.5 || pm >= 95 || opacity >= 35) {
    return 'Warning';
  }
  return 'Normal';
}

function buildSuggestions(reading) {
  const aqi = reading?.aqi ?? 0;
  const humidity = reading?.humidity ?? 50;
  const temp = reading?.temperature ?? 24;

  let headline;
  let bannerText;

  if (aqi <= 50) {
    headline = 'Clean Air Quality';
    bannerText = 'Air quality is clean and fresh. Ideal conditions for outdoor activities and natural ventilation.';
  } else if (aqi <= 100) {
    headline = 'Moderate Air Quality';
    bannerText = 'Air quality is acceptable, though unusually sensitive individuals should monitor prolonged outdoor exertion.';
  } else if (aqi <= 150) {
    headline = 'Sensitive Groups Alert';
    bannerText = 'Children, older adults, and people with asthma should reduce prolonged outdoor activity.';
  } else if (aqi <= 200) {
    headline = 'Unhealthy Air Alert';
    bannerText = 'Everyone may begin to experience health effects. Wear an N95 mask outdoors and keep windows closed.';
  } else if (aqi <= 300) {
    headline = 'Very Unhealthy Smog';
    bannerText = 'High smog alert. Avoid outdoor exercise, wear an N95/KN95 mask when commuting, and run an air purifier indoors.';
  } else {
    headline = 'Hazardous Air Emergency';
    bannerText = 'Health alert: avoid all outdoor exposure, seal doors and windows, and use indoor air filtration immediately.';
  }

  const humidityNote =
    humidity >= 70
      ? `Humidity is ${Math.round(humidity)}%. It feels muggy — turning on a fan or dehumidifier will help.`
      : humidity <= 30
        ? `Humidity is ${Math.round(humidity)}%. Air is dry — stay hydrated indoors.`
        : `Humidity is ${Math.round(humidity)}%, which is within a comfortable range.`;

  const lifeIndex = [
    {
      key: 'mask',
      title: 'Mask Advice',
      advice:
        aqi > 150
          ? 'Wear an N95/KN95 mask outdoors'
          : aqi > 100
            ? 'Recommended for sensitive groups'
            : 'No mask required right now',
    },
    {
      key: 'exercise',
      title: 'Outdoor Exercise',
      advice:
        aqi > 150
          ? 'Move workouts indoors today'
          : aqi > 100
            ? 'Reduce intense outdoor cardio'
            : 'Great conditions for outdoor exercise',
    },
    {
      key: 'ventilation',
      title: 'Windows & Ventilation',
      advice:
        aqi > 150
          ? 'Keep doors and windows tightly shut'
          : aqi > 100
            ? 'Limit opening windows near roads'
            : 'Open windows for fresh cross-breeze',
    },
    {
      key: 'purifier',
      title: 'Air Purifier',
      advice:
        aqi > 150
          ? 'Run HEPA air purifier on high mode'
          : aqi > 100
            ? 'Run purifier on auto/low mode'
            : 'Purifier not needed right now',
    },
    {
      key: 'health',
      title: 'Sensitive Groups',
      advice:
        aqi > 150
          ? 'Keep inhalers ready; stay indoors'
          : temp < 15
            ? 'Cool weather; dress warmly against cold'
            : 'Low respiratory risk for most people',
    },
    {
      key: 'commute',
      title: 'Commute & Travel',
      advice:
        aqi > 200
          ? 'Use AC recirculation mode in vehicles'
          : aqi > 100
            ? 'Avoid heavy traffic corridors if possible'
            : 'Comfortable weather for sightseeing & travel',
    },
  ];

  return {
    headline,
    bannerText,
    humidityNote,
    lifeIndex,
  };
}

module.exports = {
  calculateAqi,
  getAqiCategory,
  classifyVehicleEmission,
  buildSuggestions,
};
