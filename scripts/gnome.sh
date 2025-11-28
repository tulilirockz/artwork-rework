#!/usr/bin/env bash

WALLPAPER_NAME="$1"
REPO_NAME="${REPO_NAME:-$(basename "$(realpath "${PWD}")")}"
shift

set -eo pipefail
[ "$VERBOSE" != "" ] && set -x
set -u

WALLPAPER_PATH="$(realpath "art/${WALLPAPER_NAME}")"
WALLPAPER_META="$(yq -o=json "${WALLPAPER_PATH}/metadata.yaml" | jq -rc)"

unpack_color() {
  FIELD="${1}"
  RAW_DATA="${2}"
  shift 2
  echo "${RAW_DATA}" | cut "-f${FIELD}" -d'^' | grep -oP "#.*\ " | tr -d " "
}

# returns "primary,secondary"
get_colors() {
  IMAGE_PATH="${1}"
  shift

  MAGICK_HISTOGRAM="$(magick "${IMAGE_PATH}" -scale "50x50!" -depth 8 +dither -colors 8 -format "%c" histogram:info: | tr '\n' '^')"

  printf "%s,%s" "$(unpack_color 1 "${MAGICK_HISTOGRAM}")" "$(unpack_color 2 "${MAGICK_HISTOGRAM}")"
}

# We are handling dark mode directly since this is what GNOME does
LIGHT_FILEPATH="$(jq -rc ".file.base" <<<"${WALLPAPER_META}")"
DARK_FILEPATH="$(jq -rc ".file.dark" <<<"${WALLPAPER_META}")"
CHOSEN_FILEPATH=""

if [ "${LIGHT_FILEPATH}" != "null" ] ; then
  COLOR_ARR="$(get_colors "$(realpath -s "${WALLPAPER_PATH}/assets/${LIGHT_FILEPATH}")")"
  PRIMARY_COLOR="$(cut -f1 -d',' <<<"${COLOR_ARR}")"
  SECONDARY_COLOR="$(cut -f2 -d',' <<<"${COLOR_ARR}")"
  CHOSEN_FILEPATH="$LIGHT_FILEPATH"
elif [ "${DARK_FILEPATH}" != "null" ] ; then
  COLOR_ARR="$(get_colors "$(realpath -s "${WALLPAPER_PATH}/assets/${DARK_FILEPATH}")")"
  PRIMARY_COLOR="$(cut -f1 -d',' <<<"${COLOR_ARR}")"
  SECONDARY_COLOR="$(cut -f2 -d',' <<<"${COLOR_ARR}")"
  CHOSEN_FILEPATH="$DARK_FILEPATH"
  DARK_USED="1"
fi

WALLPAPER_PRETTYNAME="$(jq -rc ".name" <<<"${WALLPAPER_META}")"
cat <<EOF
<?xml version="1.0"?>
<!DOCTYPE wallpapers SYSTEM "gnome-wp-list.dtd">
<wallpapers>
  <wallpaper deleted="false">
    <name>${WALLPAPER_PRETTYNAME}</name>
    <filename>~/.local/share/backgrounds/$REPO_NAME/$WALLPAPER_NAME/$CHOSEN_FILEPATH</filename> 
EOF

set +u
if [ "${DARK_USED}" == "1" ] ; then
  cat <<EOF
    <filename-dark>~/.local/share/backgrounds/$REPO_NAME/$WALLPAPER_NAME/$CHOSEN_FILEPATH</filename-dark> 
EOF
fi
set -u

cat <<EOF
    <pcolor>$PRIMARY_COLOR</pcolor>
    <scolor>$SECONDARY_COLOR</scolor>
    <options>zoom</options>
    <shade_type>solid</shade_type>
  </wallpaper>
</wallpapers>
EOF

