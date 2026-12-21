## TideReport :: Interactive installation and configuration wizard
## Pure function definitions only. Supports:
##   - State-aware defaults (Enter keeps current values)
##   - Three selectable icon themes (hybrid, nerd, unicode) with live previews
##   - Inline dependency & auth badges
##   - Interactive NOAA tide station setup & validation
##   - Quick-edit menu for `tide-report configure`
##   - Atomic save after final live prompt preview

function __tide_report_wizard_cmd --description "Return 0 if command exists (respects TIDE_REPORT_TEST_CMD_MISSING)" --argument-names name
    if set -q TIDE_REPORT_TEST_CMD_MISSING; and contains -- "$name" $TIDE_REPORT_TEST_CMD_MISSING
        return 1
    end
    command -q "$name"
end

function __tide_report_wizard_ask_yn --description "Prompt yes/no with state-aware default (returns 0 for yes, 1 for no)" --argument-names prompt_text default_bool
    set -l cc (set_color brcyan)
    set -l cg (set_color brgreen)
    set -l cy (set_color bryellow)
    set -l cn (set_color normal)
    set -l hint "$cg""[""$cy""Y""$cg""/""$cy""n""$cg""]""$cn"
    if test "$default_bool" != true
        set hint "$cg""[""$cy""y""$cg""/""$cy""N""$cg""]""$cn"
    end
    set -l reply ""
    read -l -P "$cc$prompt_text $hint$cc: $cn" reply
    set -l r (string trim -- (string lower -- "$reply"))
    if test -z "$r"
        test "$default_bool" = true
        return $status
    end
    if test "$r" = y; or test "$r" = yes
        return 0
    end
    if test "$r" = n; or test "$r" = no
        return 1
    end
    test "$default_bool" = true
end

function __tide_report_wizard_dep_status --description "Print compact inline dependency/auth status badge for a module" --argument-names module moon_provider
    set -l cg (set_color brgreen)
    set -l cy (set_color bryellow)
    set -l cn (set_color normal)
    switch "$module"
        case github
            if not __tide_report_wizard_cmd gh
                echo "  ""$cy""gh: missing""$cn"" (install from https://cli.github.com/)"
            else if set -q TIDE_REPORT_TEST_GH_AUTH_FAIL
                echo "  ""$cy""gh: not authenticated""$cn"" (run 'gh auth login' after setup)"
            else if gh auth status -h github.com >/dev/null 2>&1
                echo "  ""$cg""gh: ✓ authenticated""$cn"
            else
                echo "  ""$cy""gh: not authenticated""$cn"" (run 'gh auth login' after setup)"
            end
        case weather tide
            set -l missing
            __tide_report_wizard_cmd curl; or set -a missing curl
            __tide_report_wizard_cmd jq; or set -a missing jq
            if test (count $missing) -eq 0
                echo "  ""$cg""deps: ✓ curl, jq""$cn"
            else
                echo "  ""$cy""deps: missing "(string join ", " $missing)"$cn"
            end
        case moon
            if test "$moon_provider" = wttr
                set -l missing
                __tide_report_wizard_cmd curl; or set -a missing curl
                __tide_report_wizard_cmd jq; or set -a missing jq
                if test (count $missing) -eq 0
                    echo "  ""$cg""deps: ✓ curl, jq (wttr)""$cn"
                else
                    echo "  ""$cy""deps: missing "(string join ", " $missing)" (needed for wttr)""$cn"
                end
            else
                echo "  ""$cg""deps: ✓ offline (no curl or jq required)""$cn"
            end
    end
end

function __tide_report_wizard_validate_tide_station --description "Validate NOAA tide station ID (numeric + optional live prediction check)" --argument-names station
    set -l trimmed (string trim -- "$station")
    if not string match -qr '^[0-9]+$' -- "$trimmed"
        return 1
    end
    if set -q TIDE_REPORT_DOCTOR_SKIP_NETWORK; or set -q TIDE_REPORT_TEST_SKIP_DOCTOR_NETWORK
        return 0
    end
    if not __tide_report_wizard_cmd curl; or not __tide_report_wizard_cmd jq
        return 0
    end
    set -l timeout_ms 6000
    set -q tide_report_service_timeout_millis; and set timeout_ms $tide_report_service_timeout_millis
    set -l timeout_sec (math --scale=0 "$timeout_ms / 1000")
    set -l user_agent "tide-report/unknown"
    set -q tide_report_user_agent; and set user_agent $tide_report_user_agent
    set -l current_date (command date +%Y%m%d)
    set -l url "https://api.tidesandcurrents.noaa.gov/api/prod/datagetter?product=predictions&interval=hilo&datum=MLLW&time_zone=gmt&units=metric&format=json&station=$trimmed&begin_date=$current_date&range=48"
    set -l tide_data (curl -s -A "$user_agent" --max-time $timeout_sec "$url" 2>/dev/null)
    if test $status -ne 0; or test -z "$tide_data"
        return 1
    end
    printf "%s" "$tide_data" | jq -e '.predictions | length > 0' >/dev/null 2>&1
end

function __tide_report_wizard_print_summary --description "Print staged TideReport wizard settings summary" --argument-names w_units w_theme w_github w_github_ci w_weather w_weather_fmt w_weather_loc w_moon w_moon_provider w_tide w_tide_station w_tide_level
    set -l cc (set_color brcyan)
    set -l cw (set_color brwhite)
    set -l cn (set_color normal)
    set -l unit_label "Metric (°C, km/h, m)"
    test "$w_units" = u; and set unit_label "US (°F, mph, ft)"
    set -l loc_label "IP auto-detect"
    test -n "$w_weather_loc"; and set loc_label "$w_weather_loc"
    set -l mods
    test "$w_github" = true; and set -a mods "github"
    test "$w_weather" = true; and set -a mods "weather"
    test "$w_moon" = true; and set -a mods "moon"
    test "$w_tide" = true; and set -a mods "tide"
    set -l mods_str "none"
    test (count $mods) -gt 0; and set mods_str (string join ", " $mods)

    echo "$cc""  Units:      ""$cw$unit_label$cn"
    echo "$cc""  Icon theme: ""$cw$w_theme$cn"
    echo "$cc""  Modules:    ""$cw$mods_str$cn"
    test "$w_github" = true; and echo "$cc""  GitHub CI:  ""$cw$w_github_ci$cn"
    if test "$w_weather" = true
        set -l fmt_label "medium"
        test "$w_weather_fmt" = concise; and set fmt_label "concise"
        test "$w_weather_fmt" = detailed; and set fmt_label "detailed"
        echo "$cc""  Weather:    ""$cw$fmt_label, $loc_label$cn"
    end
    test "$w_moon" = true; and echo "$cc""  Moon:       ""$cw$w_moon_provider$cn"
    test "$w_tide" = true; and echo "$cc""  Tide:       ""$cw""station $w_tide_station (level: $w_tide_level)""$cn"
end

function __tide_report_wizard_weather_location --description "Interactive weather location editor; echoes new location" --argument-names current_loc
    set -l _dir (status dirname)
    set -l cc (set_color brcyan)
    set -l cw (set_color brwhite)
    set -l cg (set_color brgreen)
    set -l cy (set_color bryellow)
    set -l cr (set_color red)
    set -l cn (set_color normal)
    set -l loc_hint '(city, postal code, or lat,lon e.g. 52.52,13.41)'

    echo "$cw""  Weather location modes:""$cn" >&2
    echo "$cc""    IP-based auto-detect""$cw"" follows your current network/location.""$cn" >&2
    echo "$cc""    Fixed location""$cw"" pins weather to one city, postal code, or coordinate pair.""$cn" >&2

    if test -n "$current_loc"
        echo "$cc""  Current fixed location: ""$cw$current_loc$cn" >&2
        if __tide_report_wizard_ask_yn "Keep current fixed location ($current_loc)?" true
            echo "$current_loc"
            return 0
        end
    end

    set -l ip_line ""
    if __tide_report_wizard_cmd curl; and __tide_report_wizard_cmd jq
        if not functions -q __tide_report_openmeteo_wizard_ip_line
            source "$_dir/_tide_report_weather_helpers.fish"
        end
        echo "$cc""Retrieving location...""$cn" >&2
        set ip_line (__tide_report_openmeteo_wizard_ip_line 5)
    end

    set -l use_ip_location true
    if test -n "$ip_line"
        echo "$cc""Detected IP-based location: ""$cw$ip_line$cn" >&2
        if __tide_report_wizard_ask_yn "Use IP-based auto-detect for weather?" true
            echo ""
            return 0
        else
            set use_ip_location false
        end
    else
        set use_ip_location false
    end

    set -l first_manual_prompt true
    set -l location_tries 0
    set -l max_location_tries 3
    while test "$use_ip_location" = false
        set -l prompt_str "$cc""Enter a fixed location ""$cw$loc_hint$cc"" or press Enter to keep IP-based auto-detect: ""$cn"
        if test -z "$ip_line"; and test "$first_manual_prompt" = true
            set prompt_str "$cc""Could not detect an IP-based location right now. Enter a fixed location ""$cw$loc_hint$cc"" or press Enter to keep IP-based auto-detect: ""$cn"
            set first_manual_prompt false
        end
        set -l reply ""
        read -l -P "$prompt_str" reply
        set -l manual (string trim -- "$reply")
        if test -z "$manual"
            echo ""
            return 0
        end
        echo "$cc""Retrieving location...""$cn" >&2
        if not functions -q _tide_report_validate_weather_location
            source "$_dir/_tide_report_validate_weather_location.fish"
        end
        set -l resolved (_tide_report_validate_weather_location "$manual")
        set -l val_status $status
        set resolved (string trim -- "$resolved")
        if test $val_status -eq 0
            if __tide_report_wizard_ask_yn "Resolved fixed location: $resolved. Save this fixed location?" true
                if string match -qr '^-?[0-9]+\.?[0-9]*\s*,\s*-?[0-9]+\.?[0-9]*$' -- "$manual"
                    set -l parts (string split ',' -- "$manual")
                    echo (string trim -- $parts[1])","(string trim -- $parts[2])
                else
                    echo "$manual"
                end
                return 0
            end
        else
            echo "$cr""Location not found or weather unavailable. Try another.""$cn" >&2
            set location_tries (math $location_tries + 1)
            if test $location_tries -ge $max_location_tries
                echo "$cy""Using IP-based auto-detection. You can set tide_report_weather_location later to pin a fixed location.""$cn" >&2
                echo ""
                return 0
            end
        end
    end
    echo ""
end

function _tide_report_run_wizard --description "Interactive TideReport configuration wizard" --argument-names default_color default_bg_color mode
    set -q mode[1]; and test -n "$mode"; or set mode install
    set -l _dir (status dirname)
    if not functions -q _tide_report_install_show_preview
        source "$_dir/_tide_report_prompt_helpers.fish"
    end
    if not functions -q __tide_report_sync_default_symbols
        source "$_dir/_tide_report_defaults.fish"
    end

    set -l cc (set_color brcyan)
    set -l ccb (set_color cyan)
    set -l cw (set_color brwhite)
    set -l cwb (set_color -o brwhite)
    set -l cg (set_color brgreen)
    set -l cy (set_color bryellow)
    set -l cr (set_color red)
    set -l cn (set_color normal)

    # --- Pitch A: State-aware working state (staged locally; committed atomically at end) ---
    set -l w_units m
    set -q tide_report_units; and test "$tide_report_units" = u; and set w_units u

    set -l w_theme hybrid
    if set -q tide_report_icon_theme; and contains -- "$tide_report_icon_theme" hybrid nerd unicode
        set w_theme "$tide_report_icon_theme"
    else if set -q tide_report_use_nerd_font; and test "$tide_report_use_nerd_font" = false
        set w_theme unicode
    end

    set -l w_github false
    set -l w_weather false
    set -l w_moon false
    set -l w_tide false
    set -l any_existing false
    for item in github weather moon tide
        if set -q tide_left_prompt_items; and contains -- $item $tide_left_prompt_items
            set any_existing true
            set "w_$item" true
        else if set -q tide_right_prompt_items; and contains -- $item $tide_right_prompt_items
            set any_existing true
            set "w_$item" true
        end
    end
    if not $any_existing
        set w_github true
        set w_weather true
        set w_moon true
        set w_tide false
    end

    set -l w_github_ci true
    set -q tide_report_github_show_ci; and test "$tide_report_github_show_ci" = false; and set w_github_ci false

    set -l w_weather_fmt medium
    if set -q tide_report_weather_format
        switch "$tide_report_weather_format"
            case "%c %t"
                set w_weather_fmt concise
            case "*%h*" "*%f*"
                set w_weather_fmt detailed
            case '*'
                set w_weather_fmt medium
        end
    end

    set -l w_weather_loc ""
    set -q tide_report_weather_location; and set w_weather_loc "$tide_report_weather_location"

    set -l w_moon_provider local
    set -q tide_report_moon_provider; and test "$tide_report_moon_provider" = wttr; and set w_moon_provider wttr

    set -l w_tide_station "8443970"
    set -q tide_report_tide_station_id; and test -n "$tide_report_tide_station_id"; and set w_tide_station "$tide_report_tide_station_id"

    set -l w_tide_level true
    set -q tide_report_tide_show_level; and test "$tide_report_tide_show_level" = false; and set w_tide_level false

    set -l header_title "TideReport Installation Wizard"
    test "$mode" = configure; and set header_title "TideReport Configuration Wizard"
    echo "$cc""────[ ""$cwb$header_title$cn$cc"" ]────""$cn"
    echo ""

    set -l run_full true
    if test "$mode" = configure
        set run_full false
        set -l menu_done false
        while not $menu_done
            echo "$cc""────────────────[ ""$cw""Current Configuration""$cc"" ]────────────────""$cn"
            __tide_report_wizard_print_summary "$w_units" "$w_theme" "$w_github" "$w_github_ci" "$w_weather" "$w_weather_fmt" "$w_weather_loc" "$w_moon" "$w_moon_provider" "$w_tide" "$w_tide_station" "$w_tide_level"
            echo ""
            echo "$cw""  What would you like to configure?""$cn"
            echo "$cc""    1""$cw"") Units (Metric / US)          ""$cc""5""$cw"") Weather format & location""$cn"
            echo "$cc""    2""$cw"") Icon theme (hybrid/nerd/uni) ""$cc""6""$cw"") Moon provider (local / wttr)""$cn"
            echo "$cc""    3""$cw"") Enable / disable modules     ""$cc""7""$cw"") Tide station & level""$cn"
            echo "$cc""    4""$cw"") GitHub (CI status)           ""$cc""8""$cw"") Run full walkthrough""$cn"
            echo "$cc""    s""$cw"") Preview & save ""$cg""[default]""$cw""       ""$cc""q""$cw"") Cancel without saving""$cn"
            set -l choice ""
            read -l -P "$cc""Select option ""$cg""[""$cy""s""$cg""]""$cc"": ""$cn" choice
            set -l c (string trim -- (string lower -- "$choice"))
            switch "$c"
                case "" s save
                    set menu_done true
                case q quit cancel
                    echo "$cy""Cancelled — no settings were changed.""$cn"
                    return 0
                case 1
                    set -l def_u 1
                    test "$w_units" = u; and set def_u 2
                    echo "$cc""────────────────[ ""$cw""Units""$cc"" ]────────────────""$cn"
                    echo "$cc""    1""$cw"") Metric (°C, km/h, m)""$cn"
                    echo "$cc""    2""$cw"") Freedom Units (°F, mph, ft)""$cn"
                    set -l reply ""
                    read -l -P "$cc""1=metric 2=US ""$cg""[""$cy$def_u$cg""]""$cc"": ""$cn" reply
                    set -l u_pick "$def_u"
                    string match -qr '^[12]$' -- (string trim -- "$reply"); and set u_pick (string trim -- "$reply")
                    test "$u_pick" = 2; and set w_units u; or set w_units m
                case 2
                    set -l def_t 1
                    test "$w_theme" = nerd; and set def_t 2
                    test "$w_theme" = unicode; and set def_t 3
                    echo "$cc""────────────────[ ""$cw""Icon Theme""$cc"" ]────────────────""$cn"
                    echo "$cc""    1""$cw"") Hybrid (default — Nerd Font + Color Emoji)""$cn"
                    set -l tide_report_units "$w_units"
                    _tide_report_install_show_preview all medium "$default_bg_color" "github,weather,moon,tide" hybrid
                    echo "$cc""    2""$cw"") Nerd Font Vector (compact, zero emoji)""$cn"
                    _tide_report_install_show_preview all medium "$default_bg_color" "github,weather,moon,tide" nerd
                    echo "$cc""    3""$cw"") Unicode / Emoji (no Nerd Font required)""$cn"
                    _tide_report_install_show_preview all medium "$default_bg_color" "github,weather,moon,tide" unicode
                    set -l reply ""
                    read -l -P "$cc""1=hybrid 2=nerd 3=unicode ""$cg""[""$cy$def_t$cg""]""$cc"": ""$cn" reply
                    set -l t_pick "$def_t"
                    string match -qr '^[1-3]$' -- (string trim -- "$reply"); and set t_pick (string trim -- "$reply")
                    switch "$t_pick"
                        case 2; set w_theme nerd
                        case 3; set w_theme unicode
                        case '*'; set w_theme hybrid
                    end
                case 3
                    echo "$cc""────────────────[ ""$cw""Modules""$cc"" ]────────────────""$cn"
                    __tide_report_wizard_ask_yn "Enable GitHub?" "$w_github"; and set w_github true; or set w_github false
                    __tide_report_wizard_ask_yn "Enable Weather?" "$w_weather"; and set w_weather true; or set w_weather false
                    __tide_report_wizard_ask_yn "Enable Moon?" "$w_moon"; and set w_moon true; or set w_moon false
                    __tide_report_wizard_ask_yn "Enable Tide?" "$w_tide"; and set w_tide true; or set w_tide false
                case 4
                    echo "$cc""────────────────[ ""$cw""GitHub""$cc"" ]────────────────""$cn"
                    __tide_report_wizard_dep_status github "$w_moon_provider"
                    set -l tide_report_units "$w_units"
                    _tide_report_install_show_preview github "" "$default_bg_color" "" "$w_theme"
                    __tide_report_wizard_ask_yn "Add GitHub to prompt?" "$w_github"; and set w_github true; or set w_github false
                    if test "$w_github" = true
                        __tide_report_wizard_ask_yn "Show CI status in GitHub item?" "$w_github_ci"; and set w_github_ci true; or set w_github_ci false
                    end
                case 5
                    echo "$cc""────────────────[ ""$cw""Weather""$cc"" ]────────────────""$cn"
                    __tide_report_wizard_dep_status weather "$w_moon_provider"
                    set -l tide_report_units "$w_units"
                    echo "$cc""    1""$cw"") Concise  ""$cn"; _tide_report_install_show_preview weather concise "$default_bg_color" "" "$w_theme"
                    echo "$cc""    2""$cw"") Medium   ""$cn"; _tide_report_install_show_preview weather medium "$default_bg_color" "" "$w_theme"
                    echo "$cc""    3""$cw"") Detailed ""$cn"; _tide_report_install_show_preview weather detailed "$default_bg_color" "" "$w_theme"
                    __tide_report_wizard_ask_yn "Add Weather to prompt?" "$w_weather"; and set w_weather true; or set w_weather false
                    if test "$w_weather" = true
                        set -l def_f 2
                        test "$w_weather_fmt" = concise; and set def_f 1
                        test "$w_weather_fmt" = detailed; and set def_f 3
                        set -l reply ""
                        read -l -P "$cc""Weather format? ""$ccb""1""$cw""=concise ""$ccb""2""$cw""=medium ""$ccb""3""$cw""=detailed ""$cg""[""$cy$def_f$cg""]""$cc"": ""$cn" reply
                        set -l f_pick "$def_f"
                        string match -qr '^[1-3]$' -- (string trim -- "$reply"); and set f_pick (string trim -- "$reply")
                        switch "$f_pick"
                            case 1; set w_weather_fmt concise
                            case 3; set w_weather_fmt detailed
                            case '*'; set w_weather_fmt medium
                        end
                        set w_weather_loc (__tide_report_wizard_weather_location "$w_weather_loc")
                    end
                case 6
                    echo "$cc""────────────────[ ""$cw""Moon""$cc"" ]────────────────""$cn"
                    __tide_report_wizard_dep_status moon "$w_moon_provider"
                    _tide_report_install_show_preview moon "" "$default_bg_color" "" "$w_theme"
                    __tide_report_wizard_ask_yn "Add Moon to prompt?" "$w_moon"; and set w_moon true; or set w_moon false
                    if test "$w_moon" = true
                        set -l def_mp 1
                        test "$w_moon_provider" = wttr; and set def_mp 2
                        echo "$cc""    1""$cw"") local (offline, zero dependencies — recommended)""$cn"
                        echo "$cc""    2""$cw"") wttr  (online via wttr.in)""$cn"
                        set -l reply ""
                        read -l -P "$cc""Moon provider? ""$cg""[""$cy$def_mp$cg""]""$cc"": ""$cn" reply
                        set -l mp_pick "$def_mp"
                        string match -qr '^[12]$' -- (string trim -- "$reply"); and set mp_pick (string trim -- "$reply")
                        test "$mp_pick" = 2; and set w_moon_provider wttr; or set w_moon_provider local
                    end
                case 7
                    echo "$cc""────────────────[ ""$cw""Tide""$cc"" ]────────────────""$cn"
                    __tide_report_wizard_dep_status tide "$w_moon_provider"
                    set -l tide_report_units "$w_units"
                    _tide_report_install_show_preview tide "" "$default_bg_color" "" "$w_theme"
                    __tide_report_wizard_ask_yn "Add Tide to prompt?" "$w_tide"; and set w_tide true; or set w_tide false
                    if test "$w_tide" = true
                        echo "$cw""  NOAA Tide Station (US-only): https://tidesandcurrents.noaa.gov/map/index.html""$cn"
                        set -l station_tries 0
                        while true
                            set -l reply ""
                            read -l -P "$cc""NOAA station ID ""$cg""[""$cy$w_tide_station$cg""]""$cc"": ""$cn" reply
                            set -l cand (string trim -- "$reply")
                            if test -z "$cand"
                                break
                            end
                            if __tide_report_wizard_validate_tide_station "$cand"
                                set w_tide_station "$cand"
                                break
                            else
                                echo "$cr""Invalid station ID or NOAA returned no predictions (got '$cand').""$cn"
                                set station_tries (math $station_tries + 1)
                                if test $station_tries -ge 3
                                    echo "$cy""Keeping station ID $w_tide_station.""$cn"
                                    break
                                end
                            end
                        end
                        __tide_report_wizard_ask_yn "Show water level height?" "$w_tide_level"; and set w_tide_level true; or set w_tide_level false
                    end
                case 8
                    set run_full true
                    set menu_done true
                case '*'
                    echo "$cy""Unknown choice '$c' — pick 1–8, s, or q.""$cn"
            end
            echo ""
        end
    end

    if $run_full
        # 1. Units
        set -l def_u 1
        test "$w_units" = u; and set def_u 2
        echo "$cc""────────────────[ ""$cw""Units""$cc"" ]────────────────""$cn"
        echo "$cw""  Use metric or US?""$cn"
        echo "$cc""    1""$cw"") Metric (°C, km/h, m)""$cn"
        echo "$cc""    2""$cw"") Freedom Units (°F, mph, ft)""$cn"
        echo ""
        set -l reply ""
        read -l -P "$cc""1=metric 2=US ""$cg""[""$cy$def_u$cg""]""$cc"": ""$cn" reply
        set -l u_pick "$def_u"
        string match -qr '^[12]$' -- (string trim -- "$reply"); and set u_pick (string trim -- "$reply")
        test "$u_pick" = 2; and set w_units u; or set w_units m
        echo ""

        # 2. Icon Theme (with live previews)
        set -l def_t 1
        test "$w_theme" = nerd; and set def_t 2
        test "$w_theme" = unicode; and set def_t 3
        set -l tide_report_units "$w_units"
        echo "$cc""────────────────[ ""$cw""Icon Theme""$cc"" ]────────────────""$cn"
        echo "$cc""    1""$cw"") Hybrid (default — Nerd Font + Color Emoji)""$cn"
        _tide_report_install_show_preview all medium "$default_bg_color" "github,weather,moon,tide" hybrid
        echo "$cc""    2""$cw"") Nerd Font Vector (compact, zero emoji)""$cn"
        _tide_report_install_show_preview all medium "$default_bg_color" "github,weather,moon,tide" nerd
        echo "$cc""    3""$cw"") Unicode / Emoji (no Nerd Font required)""$cn"
        _tide_report_install_show_preview all medium "$default_bg_color" "github,weather,moon,tide" unicode
        echo ""
        set -l reply ""
        read -l -P "$cc""1=hybrid 2=nerd 3=unicode ""$cg""[""$cy$def_t$cg""]""$cc"": ""$cn" reply
        set -l t_pick "$def_t"
        string match -qr '^[1-3]$' -- (string trim -- "$reply"); and set t_pick (string trim -- "$reply")
        switch "$t_pick"
            case 2; set w_theme nerd
            case 3; set w_theme unicode
            case '*'; set w_theme hybrid
        end
        echo ""

        # 3. GitHub
        echo "$cc""────────────────[ ""$cw""GitHub""$cc"" ]────────────────""$cn"
        __tide_report_wizard_dep_status github "$w_moon_provider"
        _tide_report_install_show_preview github "" "$default_bg_color" "" "$w_theme"
        echo ""
        __tide_report_wizard_ask_yn "Add GitHub to prompt?" "$w_github"; and set w_github true; or set w_github false
        if test "$w_github" = true
            __tide_report_wizard_ask_yn "Show CI status in GitHub item?" "$w_github_ci"; and set w_github_ci true; or set w_github_ci false
        end
        echo ""

        # 4. Weather
        echo "$cc""────────────────[ ""$cw""Weather""$cc"" ]───────────────""$cn"
        __tide_report_wizard_dep_status weather "$w_moon_provider"
        echo "$cw""  Weather format samples:""$cn"
        echo "$cc""    1""$cw"") Concise  ""$cn"; _tide_report_install_show_preview weather concise "$default_bg_color" "" "$w_theme"
        echo "$cc""    2""$cw"") Medium   ""$cn"; _tide_report_install_show_preview weather medium "$default_bg_color" "" "$w_theme"
        echo "$cc""    3""$cw"") Detailed ""$cn"; _tide_report_install_show_preview weather detailed "$default_bg_color" "" "$w_theme"
        echo ""
        __tide_report_wizard_ask_yn "Add Weather to prompt?" "$w_weather"; and set w_weather true; or set w_weather false
        if test "$w_weather" = true
            set -l def_f 2
            test "$w_weather_fmt" = concise; and set def_f 1
            test "$w_weather_fmt" = detailed; and set def_f 3
            set -l reply ""
            read -l -P "$cc""Weather format? ""$ccb""1""$cw""=concise ""$ccb""2""$cw""=medium ""$ccb""3""$cw""=detailed ""$cg""[""$cy$def_f$cg""]""$cc"": ""$cn" reply
            set -l f_pick "$def_f"
            string match -qr '^[1-3]$' -- (string trim -- "$reply"); and set f_pick (string trim -- "$reply")
            switch "$f_pick"
                case 1; set w_weather_fmt concise
                case 3; set w_weather_fmt detailed
                case '*'; set w_weather_fmt medium
            end
            set w_weather_loc (__tide_report_wizard_weather_location "$w_weather_loc")
        end
        echo ""

        # 5. Moon
        echo "$cc""────────────────[ ""$cw""Moon""$cc"" ]────────────────""$cn"
        __tide_report_wizard_dep_status moon "$w_moon_provider"
        _tide_report_install_show_preview moon "" "$default_bg_color" "" "$w_theme"
        echo ""
        __tide_report_wizard_ask_yn "Add Moon to prompt?" "$w_moon"; and set w_moon true; or set w_moon false
        if test "$w_moon" = true
            set -l def_mp 1
            test "$w_moon_provider" = wttr; and set def_mp 2
            echo "$cc""    1""$cw"") local (offline, zero dependencies — recommended)""$cn"
            echo "$cc""    2""$cw"") wttr  (online via wttr.in)""$cn"
            set -l reply ""
            read -l -P "$cc""Moon provider? ""$cg""[""$cy$def_mp$cg""]""$cc"": ""$cn" reply
            set -l mp_pick "$def_mp"
            string match -qr '^[12]$' -- (string trim -- "$reply"); and set mp_pick (string trim -- "$reply")
            test "$mp_pick" = 2; and set w_moon_provider wttr; or set w_moon_provider local
        end
        echo ""

        # 6. Tide (Pitch B: interactive station ID + show_level)
        echo "$cc""────────────────[ ""$cw""Tide""$cc"" ]────────────────""$cn"
        __tide_report_wizard_dep_status tide "$w_moon_provider"
        _tide_report_install_show_preview tide "" "$default_bg_color" "" "$w_theme"
        echo ""
        __tide_report_wizard_ask_yn "Add Tide to prompt?" "$w_tide"; and set w_tide true; or set w_tide false
        if test "$w_tide" = true
            echo "$cw""  NOAA Tide Station (US-only): https://tidesandcurrents.noaa.gov/map/index.html""$cn"
            set -l station_tries 0
            while true
                set -l reply ""
                read -l -P "$cc""NOAA station ID ""$cg""[""$cy$w_tide_station$cg""]""$cc"": ""$cn" reply
                set -l cand (string trim -- "$reply")
                if test -z "$cand"
                    break
                end
                if __tide_report_wizard_validate_tide_station "$cand"
                    set w_tide_station "$cand"
                    break
                else
                    echo "$cr""Invalid station ID or NOAA returned no predictions (got '$cand').""$cn"
                    set station_tries (math $station_tries + 1)
                    if test $station_tries -ge 3
                        echo "$cy""Keeping station ID $w_tide_station.""$cn"
                        break
                    end
                end
            end
            __tide_report_wizard_ask_yn "Show water level height?" "$w_tide_level"; and set w_tide_level true; or set w_tide_level false
        end
        echo ""
    end

    # --- Pitch C: Final Summary + Live Prompt Preview + Atomic Commit ---
    set -l selected_csv_list
    test "$w_github" = true; and set -a selected_csv_list github
    test "$w_weather" = true; and set -a selected_csv_list weather
    test "$w_moon" = true; and set -a selected_csv_list moon
    test "$w_tide" = true; and set -a selected_csv_list tide
    set -l selected_csv (string join "," $selected_csv_list)

    echo "$cc""────────────────[ ""$cw""Summary & Preview""$cc"" ]────────────────""$cn"
    __tide_report_wizard_print_summary "$w_units" "$w_theme" "$w_github" "$w_github_ci" "$w_weather" "$w_weather_fmt" "$w_weather_loc" "$w_moon" "$w_moon_provider" "$w_tide" "$w_tide_station" "$w_tide_level"
    echo ""
    if test -n "$selected_csv"
        set -l tide_report_units "$w_units"
        _tide_report_install_show_preview all "$w_weather_fmt" "$default_bg_color" "$selected_csv" "$w_theme"
        echo ""
    end

    if not __tide_report_wizard_ask_yn "Save and apply these settings?" true
        echo "$cy""Cancelled — no settings were changed.""$cn"
        return 0
    end

    # Atomic commit of all universal variables
    set -U tide_report_units "$w_units"
    set -U tide_report_icon_theme "$w_theme"
    __tide_report_sync_default_symbols U "$w_theme"
    set -U tide_report_github_show_ci "$w_github_ci"
    switch "$w_weather_fmt"
        case concise
            set -U tide_report_weather_format "%c %t"
        case detailed
            set -l h_icon "💧"
            test "$w_theme" = nerd; and set h_icon "󰖌"
            set -U tide_report_weather_format "%c %t (%f) $h_icon%h %d%w"
        case '*'
            set -U tide_report_weather_format "%c %t %d%w"
    end
    set -U tide_report_weather_location "$w_weather_loc"
    set -U tide_report_moon_provider "$w_moon_provider"
    set -U tide_report_tide_station_id "$w_tide_station"
    set -U tide_report_tide_show_level "$w_tide_level"

    set -l left_add ""
    test "$w_github" = true; and set left_add github
    set -l right_list
    test "$w_weather" = true; and set -a right_list weather
    test "$w_moon" = true; and set -a right_list moon
    test "$w_tide" = true; and set -a right_list tide
    _tide_report_sync_prompt_items "$left_add" (string join " " $right_list)

    if test (count $selected_csv_list) -gt 0
        set -l msg ""
        if test "$w_github" = true
            set msg "Added: github (left)"
            if test (count $right_list) -gt 0
                set msg "$msg, "(string join ", " $right_list)" (right)"
            end
        else
            set msg "Added: "(string join ", " $right_list)" (right)"
        end
        echo "$cw$msg.$cn"
    else
        echo "$cw""Removed all TideReport prompt items.""$cn"
    end
    type -q tide && tide reload 2>/dev/null; or true
    echo "$cw""You may need to run '""$ccb""tide reload""$cw""' or start a new session to see your prompt.""$cn"
    echo "$cw""To reconfigure TideReport later, run '""$ccb""tide-report configure""$cw""' or '""$ccb""fisher update MrBasa/TideReport@v2""$cw""'.""$cn"
end
