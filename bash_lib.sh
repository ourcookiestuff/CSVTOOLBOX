#!/usr/bin/env bash
# Funkcje pomocnicze dla csv_tool.sh

set -o errexit
set -o pipefail
set -o nounset

log_info()  { printf '[INFO] %s\n' "$*" >&2; }
log_warn()  { printf '[WARN] %s\n' "$*" >&2; }
log_error() { printf '[ERROR] %s\n' "$*" >&2; }

die() { log_error "$*"; exit 1; }

mktemp_file() {
  local f
  if f="$(mktemp 2>/dev/null)"; then
    printf '%s' "$f"
    return 0
  fi
  f="/tmp/csvtool.$$.$RANDOM"
  : > "$f" || return 1
  printf '%s' "$f"
}

require_readable_file() {
  local path="$1"
  [[ -n "$path" ]] || die "Plik wejściowy nie został podany"
  [[ -f "$path" ]] || die "Plik wejściowy nie znaleziony: $path"
  [[ -r "$path" ]] || die "Brak praw do odczytu pliku: $path"
}

require_writable_target() {
  local path="$1"
  [[ -n "$path" ]] || return 0
  local dir
  dir="$(dirname "$path")"
  [[ -d "$dir" ]] || die "Nie znaleziono katalogu: $dir"
  [[ -w "$dir" ]] || die "Brak praw zapisu do katalogu: $dir"
}

trim() {
  echo "$1" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'
}

is_integer() { [[ "$1" =~ ^-?[0-9]+$ ]]; }

head_preview() {
  local file="$1"
  local n="$2"
  require_readable_file "$file"
  is_integer "$n" || die "Liczba linii preview musi być liczbą"
  [[ "$n" -ge 0 ]] || die "Liczba linii preview musi być >= 0"
  head -n "$n" "$file"
}

on_error() {
  local exit_code=$?
  local line_no=$1
  log_error "Błąd wykonania (exit=$exit_code) w linii $line_no"
  exit "$exit_code"
}

ensure_single_char() {
  local what="$1" val="$2"
  [[ -n "$val" ]] || die "$what nie może być puste"
  [[ "${#val}" -eq 1 ]] || die "$what musi być pojedynczym znakiem"
}