#!/bin/sh
# Regenerates src/pure_awk.ab from src/pure.awk, dropping comment lines.
set -eu
cd "$(dirname "$0")/.."
{
	printf '%s\n' '// Generated from src/pure.awk by scripts/embed-awk.sh. Do not edit.'
	printf 'pub const pure_awk = "'
	sed -e '/^[[:space:]]*#/d' -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/{/\\{/g' src/pure.awk
	printf '"\n'
} >src/pure_awk.ab
