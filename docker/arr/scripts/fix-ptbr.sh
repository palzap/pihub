#!/bin/bash
# Sonarr/Radarr "Custom Script" on import: MKVs often tag Brazilian Portuguese tracks as plain "por",
# so Jellyfin's Portuguese preference may pick them. Relabel those tracks "und" (title kept) so pt-PT wins.
[ "${radarr_eventtype:-$sonarr_eventtype}" = Test ] && exit 0
fix() {
  local f="$1"; [[ "$f" == *.mkv && -f "$f" ]] || return 0
  local ids; ids=$(mkvmerge -J "$f" | jq -r '.tracks[] | select(.properties.language=="por" and ((.properties.track_name // "") | test("bra[sz]il|pt-?br|\\(br\\)";"i"))) | .id + 1')
  [ -z "$ids" ] && return 0
  local args=(); for i in $ids; do args+=(--edit "track:$i" --set language=und); done
  mkvpropedit -q "$f" "${args[@]}" && echo "pt-BR relabelled: $f ($ids)"
}
if [ -n "$1" ]; then for f in "$@"; do fix "$f"; done
else fix "${radarr_moviefile_path:-$sonarr_episodefile_path}"; fi
exit 0
