## TideReport :: Plugin version and Fisher lifecycle events

## Plugin version (single source of truth for display and API client string)
set -g _tide_report_version "2.0.2"

## Install TideReport defaults and register prompt items on Fisher install event.
function _tide_report_install --description "Install TideReport defaults and prompt items on fisher event" --on-event tide_report_install
    _tide_report_do_install install
end

## Handle Fisher update event: clear cache and re-run install logic.
function _tide_report_update --description "Handle fisher update: clear TideReport cache and re-run install" --on-event tide_report_update
    command rm -rf ~/.cache/tide-report
    _tide_report_do_install update
end

## Uninstall TideReport: remove prompt items, variables, functions, and cache on Fisher uninstall.
function _tide_report_uninstall --description "Handle fisher uninstall: remove TideReport items, vars, functions, and cache" --on-event tide_report_uninstall
    _tide_report_do_uninstall
end
