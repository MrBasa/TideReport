## TideReport :: Moon phase math helpers (compact Meeus ecliptic model)
##
## Based on Jean Meeus, "Astronomical Algorithms" (2nd ed.), Ch. 25 & Ch. 47:
##   - Solar ecliptic longitude (3-term equation of center)
##   - Lunar ecliptic longitude (top 6 periodic terms: equation of center,
##     evection, variation, 2nd harmonic, annual equation, ecliptic reduction)
##   - Lunar ecliptic latitude (principal inclination term for illumination)
##
## Computes geocentric ecliptic elongation directly in [0, 360) degrees and
## normalized phase fraction in [0, 1), avoiding RA/dec transforms, acos domain
## errors, and New/Full Moon sign-flip discontinuities.

## Evaluate floating-point math expressions with maximum precision.
function __tide_report_moon_eval --description "Evaluate moon math expression at max precision" --argument-names expression
    math --scale=max -- "$expression"
end

## Convert Unix time (seconds) to days since J2000.0 epoch (JD 2451545.0).
function __tide_report_moon_to_days --description "Convert Unix time to days since J2000 epoch" --argument-names unix_time
    if test -z "$unix_time"
        return 1
    end
    __tide_report_moon_eval "($unix_time) / 86400 - 10957.5"
end

## Compute Sun true ecliptic longitude (deg) and mean anomaly M (rad) at Julian centuries T.
function __tide_report_moon_sun_longitude --description "Compute Sun ecliptic longitude (deg) and mean anomaly (rad) for Julian centuries T" --argument-names T
    set -l rad 0.01745329251994329577
    set -l L0 (__tide_report_moon_eval "280.46646 + 36000.76983 * ($T)")
    set -l M (__tide_report_moon_eval "$rad * (357.52911 + 35999.05029 * ($T))")
    set -l C (__tide_report_moon_eval "1.914602 * sin($M) + 0.019993 * sin(2 * ($M)) + 0.000289 * sin(3 * ($M))")
    set -l lon (__tide_report_moon_eval "($L0) + ($C)")
    printf "%s\n%s\n" $lon $M
end

## Compute Moon ecliptic longitude and latitude (deg) at Julian centuries T using top 6 Meeus terms.
function __tide_report_moon_lunar_coords --description "Compute Moon ecliptic lon/lat (deg) for Julian centuries T and Sun mean anomaly" --argument-names T sun_M
    set -l rad 0.01745329251994329577
    set -l Lp (__tide_report_moon_eval "218.3164477 + 481267.88123421 * ($T)")
    set -l D (__tide_report_moon_eval "$rad * (297.8501921 + 445267.1114034 * ($T))")
    set -l Mp (__tide_report_moon_eval "$rad * (134.9633964 + 477198.8675055 * ($T))")
    set -l F (__tide_report_moon_eval "$rad * (93.2720950 + 483202.0175233 * ($T))")
    set -l lon (__tide_report_moon_eval "($Lp) + 6.288774 * sin($Mp) + 1.274027 * sin(2 * ($D) - ($Mp)) + 0.658314 * sin(2 * ($D)) + 0.213618 * sin(2 * ($Mp)) - 0.185116 * sin($sun_M) - 0.114332 * sin(2 * ($F))")
    set -l lat (__tide_report_moon_eval "5.128122 * sin($F)")
    printf "%s\n%s\n" $lon $lat
end

## Compute geocentric ecliptic elongation in [0, 360) deg and lunar ecliptic latitude (deg) from Unix time.
function __tide_report_moon_elongation_and_lat_from_unix --description "Compute Moon-Sun ecliptic elongation and lunar latitude (deg) from Unix time" --argument-names unix_time
    set -l d (__tide_report_moon_to_days "$unix_time" 2>/dev/null)
    if test $status -ne 0; or test -z "$d"
        return 1
    end
    set -l T (__tide_report_moon_eval "($d) / 36525")
    set -l sun_vals (__tide_report_moon_sun_longitude "$T")
    set -l s_lon $sun_vals[1]
    set -l s_M $sun_vals[2]
    set -l moon_vals (__tide_report_moon_lunar_coords "$T" "$s_M")
    set -l m_lon $moon_vals[1]
    set -l m_lat $moon_vals[2]

    set -l elong (__tide_report_moon_eval "((($m_lon) - ($s_lon)) % 360 + 360) % 360")
    if test -z "$elong"
        return 1
    end
    if test "$elong" -ge 360; or test "$elong" -lt 0
        set elong 0
    end
    printf "%s\n%s\n" $elong $m_lat
end

## Compute normalized lunar phase fraction in [0, 1) from Unix time.
## 0.00 = New Moon, 0.25 = First Quarter, 0.50 = Full Moon, 0.75 = Last Quarter.
function __tide_report_moon_phase_fraction_from_unix --description "Compute normalized lunar phase fraction from Unix time" --argument-names unix_time
    set -l vals (__tide_report_moon_elongation_and_lat_from_unix "$unix_time")
    if test $status -ne 0; or test (count $vals) -lt 1
        return 1
    end
    set -l phase (__tide_report_moon_eval "($vals[1]) / 360")
    if test -z "$phase"
        return 1
    end
    if test "$phase" -ge 1; or test "$phase" -lt 0
        set phase 0
    end
    echo $phase
end

## Compute illumination percentage (0–100) from Unix time.
## Uses geocentric elongation with lunar ecliptic latitude: (1 - cos(lat) * cos(elong)) / 2 * 100.
## Returns nothing and exits non-zero if elongation cannot be computed.
function __tide_report_moon_illumination_from_unix --description "Compute moon illumination percentage (0–100) from Unix time" --argument-names unix_time
    set -l vals (__tide_report_moon_elongation_and_lat_from_unix "$unix_time")
    if test $status -ne 0; or test (count $vals) -lt 2
        return 1
    end
    set -l rad 0.01745329251994329577
    __tide_report_moon_eval "(1 - cos(($vals[2]) * $rad) * cos(($vals[1]) * $rad)) / 2 * 100"
end
