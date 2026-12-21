#!/usr/bin/env node
/**
 * Generate deterministic moon reference fixture from high-precision Jean Meeus
 * equations ("Astronomical Algorithms", 2nd ed., Ch. 25, 47, 48).
 *
 * Uses 27 lunar longitude terms, 10 latitude terms, secular T^2..T^4 terms,
 * solar aberration, selenocentric phase angle, and Delta-T (~69.2s for 2025-2026)
 * so the fixture serves as an independent astronomical reference (~0.01 deg / <1 min)
 * rather than duplicating TideReport's compact 6-term Fish model.
 *
 * Output: test/fixtures/moon/meeus_reference.json
 */

import { writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const scriptDir = dirname(fileURLToPath(import.meta.url));
const outFile = resolve(scriptDir, '../test/fixtures/moon/meeus_reference.json');

const RAD = Math.PI / 180;
const DELTA_T_SECONDS = 69.2; // TT - UT1 approximation for 2025-2026

function norm360(deg) {
  return ((deg % 360) + 360) % 360;
}

function unixToJde(unixSeconds) {
  return (unixSeconds + DELTA_T_SECONDS) / 86400 + 2440587.5;
}

// Meeus Ch. 25: apparent solar ecliptic longitude (deg) and Earth-Sun distance (km).
function sunPositionMeeus(jde) {
  const T = (jde - 2451545.0) / 36525.0;
  const T2 = T * T;
  const L0 = norm360(280.46646 + 36000.76983 * T + 0.0003032 * T2);
  const M = norm360(357.52911 + 35999.05029 * T - 0.0001537 * T2);
  const Mr = M * RAD;
  const C =
    (1.914602 - 0.004817 * T - 0.000014 * T2) * Math.sin(Mr) +
    (0.019993 - 0.000101 * T) * Math.sin(2 * Mr) +
    0.000289 * Math.sin(3 * Mr);
  const omega = (125.04 - 1934.136 * T) * RAD;
  const lon = norm360(L0 + C - 0.00569 - 0.00478 * Math.sin(omega));

  const e = 0.016708634 - 0.000042037 * T;
  const v = (M + C) * RAD;
  const distKm = ((1.000001018 * (1 - e * e)) / (1 + e * Math.cos(v))) * 149597870.7;

  return { lon, distKm, nutationDeg: -0.00478 * Math.sin(omega) };
}

// Meeus Ch. 47: lunar apparent ecliptic longitude/latitude (deg) and distance (km).
const LUNAR_LON_TERMS = [
  [0, 0, 1, 0, 6288774, -20905355],
  [2, 0, -1, 0, 1274027, -3699111],
  [2, 0, 0, 0, 658314, -2955968],
  [0, 0, 2, 0, 213618, -569925],
  [0, 1, 0, 0, -185116, 48888],
  [0, 0, 0, 2, -114332, -3149],
  [2, 0, -2, 0, 58793, 246158],
  [2, -1, -1, 0, 57066, -152138],
  [2, 0, 1, 0, 53322, -170733],
  [2, -1, 0, 0, 45758, -204586],
  [0, 1, -1, 0, -40923, -129620],
  [1, 0, 0, 0, -34720, 108743],
  [0, 1, 1, 0, -30383, 104755],
  [2, 0, 0, -2, 15327, 10321],
  [0, 0, 1, 2, -12528, 0],
  [0, 0, 1, -2, 10980, 79661],
  [4, 0, -1, 0, 10675, -34782],
  [0, 0, 3, 0, 10034, -23210],
  [4, 0, -2, 0, 8548, -21636],
  [2, 1, -1, 0, -7888, 24208],
  [2, 1, 0, 0, -6766, 30824],
  [1, 0, -1, 0, -5163, -8379],
  [1, 1, 0, 0, 4987, -16675],
  [2, -1, 1, 0, 4036, -12831],
  [2, 0, 2, 0, 3994, -10445],
  [4, 0, 0, 0, 3861, -11650],
  [2, 0, -3, 0, 3665, 14403],
];

const LUNAR_LAT_TERMS = [
  [0, 0, 0, 1, 5128122],
  [0, 0, 1, 1, 280602],
  [0, 0, 1, -1, 277693],
  [2, 0, 0, -1, 173237],
  [2, 0, -1, 1, 55413],
  [2, 0, -1, -1, 46271],
  [2, 0, 0, 1, 32573],
  [0, 0, 2, 1, 17198],
  [2, 0, 1, -1, 9266],
  [0, 0, 2, -1, 8822],
];

function moonPositionMeeus(jde, nutationDeg) {
  const T = (jde - 2451545.0) / 36525.0;
  const T2 = T * T;
  const T3 = T2 * T;
  const T4 = T2 * T2;

  const Lp = norm360(
    218.3164477 + 481267.88123421 * T - 0.0015786 * T2 + T3 / 538841 - T4 / 65194000,
  );
  const D = norm360(
    297.8501921 + 445267.1114034 * T - 0.0018819 * T2 + T3 / 545868 - T4 / 113065000,
  );
  const M = norm360(357.5291092 + 35999.0502909 * T - 0.0001536 * T2 + T3 / 24490000);
  const Mp = norm360(
    134.9633964 + 477198.8675055 * T + 0.0087414 * T2 + T3 / 69699 - T4 / 14712000,
  );
  const F = norm360(
    93.272095 + 483202.0175233 * T - 0.0036539 * T2 - T3 / 3526000 + T4 / 863310000,
  );

  const E = 1 - 0.002516 * T - 0.0000074 * T2;
  const E2 = E * E;

  let sl = 0;
  let sr = 0;
  for (const [d, m, mp, f, cl, cr] of LUNAR_LON_TERMS) {
    const arg = (d * D + m * M + mp * Mp + f * F) * RAD;
    const ef = Math.abs(m) === 0 ? 1 : Math.abs(m) === 1 ? E : E2;
    sl += cl * ef * Math.sin(arg);
    sr += cr * ef * Math.cos(arg);
  }

  let sb = 0;
  for (const [d, m, mp, f, cb] of LUNAR_LAT_TERMS) {
    const arg = (d * D + m * M + mp * Mp + f * F) * RAD;
    sb += cb * Math.sin(arg);
  }

  return {
    lon: norm360(Lp + sl / 1e6 + nutationDeg),
    lat: sb / 1e6,
    distKm: 385000.56 + sr / 1000,
  };
}

// Meeus Ch. 48: ecliptic phase fraction [0, 1) and illuminated percentage [0, 100].
function getMoonReference(unixSeconds) {
  const jde = unixToJde(unixSeconds);
  const sun = sunPositionMeeus(jde);
  const moon = moonPositionMeeus(jde, sun.nutationDeg);

  const elongDeg = norm360(moon.lon - sun.lon);
  const phaseFraction = elongDeg / 360;

  const cosPsi = Math.max(-1, Math.min(1, Math.cos(moon.lat * RAD) * Math.cos(elongDeg * RAD)));
  const psi = Math.acos(cosPsi);
  const inc = Math.atan2(sun.distKm * Math.sin(psi), moon.distKm - sun.distKm * Math.cos(psi));
  const illumination = ((1 + Math.cos(inc)) / 2) * 100;

  return { elongDeg, phaseFraction, illumination };
}

const PHASE_NAMES = [
  'New Moon',
  'Waxing Crescent',
  'First Quarter',
  'Waxing Gibbous',
  'Full Moon',
  'Waning Gibbous',
  'Last Quarter',
  'Waning Crescent',
];

function centeredPhaseName(phaseFraction) {
  const bucket = ((Math.floor(phaseFraction * 8 + 0.5) % 8) + 8) % 8;
  return PHASE_NAMES[bucket];
}

// Locate exact primary phase instants (0, 90, 180, 270 deg) by bisection over [startUnix, endUnix].
function findPrimaryPhases(startUnix, endUnix) {
  const targets = [
    [0, 'New Moon'],
    [90, 'First Quarter'],
    [180, 'Full Moon'],
    [270, 'Last Quarter'],
  ];
  const step = 6 * 3600;
  const events = [];

  let prevT = startUnix;
  let prevEl = getMoonReference(prevT).elongDeg;

  for (let t = startUnix + step; t <= endUnix; t += step) {
    const el = getMoonReference(t).elongDeg;
    for (const [deg, name] of targets) {
      const d1 = ((prevEl - deg + 540) % 360) - 180;
      const d2 = ((el - deg + 540) % 360) - 180;
      if (d1 <= 0 && d2 > 0 && d2 - d1 < 90) {
        let lo = prevT;
        let hi = t;
        for (let iter = 0; iter < 30; iter += 1) {
          const mid = (lo + hi) / 2;
          const dm = ((getMoonReference(mid).elongDeg - deg + 540) % 360) - 180;
          if (dm < 0) {
            lo = mid;
          } else {
            hi = mid;
          }
        }
        const unix = Math.round((lo + hi) / 2);
        events.push({
          unix,
          utc: new Date(unix * 1000).toISOString().slice(0, 16) + 'Z',
          phase: name,
          phase_fraction: deg / 360,
        });
      }
    }
    prevT = t;
    prevEl = el;
  }

  return events;
}

// 6-hour cadence gives strong coverage across >4 complete lunations.
const startUnix = Date.UTC(2025, 0, 1, 0, 0, 0) / 1000;
const count = 520;
const stepSeconds = 6 * 3600;

const samples = [];
for (let i = 0; i < count; i += 1) {
  const unix = startUnix + i * stepSeconds;
  const moon = getMoonReference(unix);
  samples.push({
    unix,
    phase_fraction: Number(moon.phaseFraction.toFixed(9)),
    illumination: Number(moon.illumination.toFixed(6)),
    phase: centeredPhaseName(moon.phaseFraction),
  });
}

const primaryPhases = findPrimaryPhases(
  Date.UTC(2025, 0, 1, 0, 0, 0) / 1000,
  Date.UTC(2027, 0, 1, 0, 0, 0) / 1000,
);

const fixture = {
  source: 'Jean Meeus, Astronomical Algorithms (2nd ed.), Ch. 25, 47 (27 lon / 10 lat terms), 48',
  generated_at_utc: new Date().toISOString(),
  cadence_hours: 6,
  timezone: 'UTC',
  notes:
    'Independent high-precision astronomical reference (~0.01 deg / <1 min). Centered 8-phase buckets.',
  samples,
  primary_phases: primaryPhases,
};

writeFileSync(outFile, `${JSON.stringify(fixture, null, 2)}\n`, 'utf8');
console.log(
  `Wrote ${samples.length} samples and ${primaryPhases.length} primary phases to ${outFile}`,
);
