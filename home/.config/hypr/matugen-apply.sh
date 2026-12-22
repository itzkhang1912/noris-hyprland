#!/usr/bin/env bash
# Run matugen with the adaptive scheme:
#   neutral (black & white) wallpapers -> monochrome (white/gray palette)
#   colourful ones                     -> tonal-spot (keeps their hue)
#
# Usage: matugen-apply.sh IMAGE [extra matugen args...]
set -uo pipefail

img=${1:?usage: matugen-apply.sh IMAGE}
shift

neutral=$(magick "$img" -colorspace HSL -channel G -separate +channel \
    -format "%[fx:mean<0.1?1:0]" info: 2>/dev/null || echo 0)

if [[ "$neutral" = 1 ]]; then
    exec matugen image "$img" -t scheme-monochrome "$@"
fi
exec matugen image "$img" -t scheme-tonal-spot "$@"
