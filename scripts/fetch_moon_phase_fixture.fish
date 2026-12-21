#!/usr/bin/env fish
## Generate moon phase reference fixture from high-precision Jean Meeus equations.
##
## Historical note: this script previously fetched wttr.in and later used SunCalc.
## It now generates an independent high-precision Meeus Ch. 25/47/48 reference.
##
## Usage: fish scripts/fetch_moon_phase_fixture.fish
## Output: test/fixtures/moon/meeus_reference.json

set -l script_dir (status dirname)
set -l generator "$script_dir/generate_moon_meeus_fixture.mjs"

if not command -sq node
    echo "fetch_moon_phase_fixture.fish: node is required to generate the Meeus fixture" >&2
    exit 1
end

if not test -f "$generator"
    echo "fetch_moon_phase_fixture.fish: missing generator script: $generator" >&2
    exit 1
end

node "$generator"
exit $status
