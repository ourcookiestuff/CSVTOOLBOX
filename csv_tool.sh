#!/usr/bin/env bash
# csv_tool.sh - proste narzędzie do analizy i wstępnego przetwarzania CSV

set -o errexit
set -o pipefail
set -o nounset

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

source "$SCRIPT_DIR/bash_lib.sh"
trap 'on_error $LINENO' ERR

PERL_SCRIPT="$SCRIPT_DIR/csv_analyze.pl"

print_help() {
    cat <<'EOF'
Użycie:
  csv_tool.sh [OPCJE]

Opcje:
  -i PLIK     plik wejściowy CSV (wymagany)
  -o PLIK     plik wyjściowy CSV (opcjonalny; jeśli brak – wynik nie jest zapisywany)
  -c KOLUMNY  kolumny do wyboru (nazwy lub numery oddzielone przecinkami,
              np. "name,age" albo "1,3,5")
  -f WYRAŻ    wyrażenie filtrujące (można podać wiele razy),
              np. "age>20", "name!=Jan", "city~Warsz"
  -s KOLUMNA  kolumna, dla której liczone są statystyki
  -d ZNAK     separator CSV (domyślnie: ,)
  -p N        podgląd pierwszych N linii pliku wejściowego i zakończenie
  -h          wyświetla tę pomoc i kończy działanie (kod 0)

Uwagi:
  * Filtrowanie działa na wybranych kolumnach (jeśli użyto -c),
    w przeciwnym razie na wszystkich kolumnach.
  * Obsługiwane operatory filtrów:
      =, ==, !=, >, >=, <, <=, ~ (dopasowanie wyrażenia regularnego)
  * Przetwarzanie CSV oraz statystyki realizowane są w skrypcie Perla.

Przykłady:
  csv_tool.sh -i examples/data_ok.csv -c name,age -f "age>20" -s age -o out.csv
  csv_tool.sh -i data.csv -f "salary>=5000" -f "city~Warsz"
EOF
}

# Zmienne domyślne
INPUT="" # plik wejściowy
OUTPUT="" # plik wyjściowy
COLUMNS="" # wybrane kolumny
STATS_COL="" # kolumna do statystyk
DELIM="," # separator CSV
PREVIEW="" # liczba linii do podglądu
FILTERS=() # tablica filtrów

# Parsowanie opcji wiersza poleceń
while getopts ":i:o:c:f:s:d:p:h" opt; do
    case $opt in
        i) INPUT="$OPTARG" ;;
        o) OUTPUT="$OPTARG" ;;
        c) COLUMNS="$OPTARG" ;;
        f) FILTERS+=("$OPTARG") ;;
        s) STATS_COL="$OPTARG" ;;
        d) DELIM="$OPTARG" ;;
        p) PREVIEW="$OPTARG" ;;
        h) print_help; exit 0 ;;
        \?)
            die "Nieznana opcja: -$OPTARG (spróbuj -h)"
            ;;
        :)
            die "Opcja -$OPTARG wymaga argumentu (spróbuj -h)"
            ;;
    esac
done

# Sprawdzenie zależności i plików
command -v perl >/dev/null 2>&1 || die "Nie znaleziono interpretera Perl"
[[ -f "$PERL_SCRIPT" ]] || die "Brak skryptu Perla: $PERL_SCRIPT"
[[ -r "$PERL_SCRIPT" ]] || die "Brak praw do odczytu skryptu Perla"

require_readable_file "$INPUT" 
require_writable_target "$OUTPUT"

# Separator musi być jednym znakiem
ensure_single_char "Separator CSV" "$DELIM"

# Pliki tymczasowe
TMP_FILE="$(mktemp_file)" || die "Nie można utworzyć pliku tymczasowego"
cleanup() { rm -f "$TMP_FILE" 2>/dev/null || true; }
trap cleanup EXIT

cp "$INPUT" "$TMP_FILE" || die "Nie można skopiować pliku wejściowego"

# Tryb podglądu
if [[ -n "$PREVIEW" ]]; then
  head_preview "$TMP_FILE" "$PREVIEW"
  exit 0
fi

# Usunięcie zbędnych spacji z listy kolumn
COLUMNS="$(trim "$COLUMNS")"

# Budowanie komendy Perl
PERL_CMD=(
  perl "$PERL_SCRIPT"
  --input "$TMP_FILE"
  --delimiter "$DELIM"
)

if [[ -n "$COLUMNS" ]]; then
  PERL_CMD+=( --columns "$COLUMNS" )
fi

if [[ ${#FILTERS[@]} -gt 0 ]]; then
  for expr in "${FILTERS[@]}"; do
    PERL_CMD+=( --filter "$expr" )
  done
fi

if [[ -n "$STATS_COL" ]]; then
  PERL_CMD+=( --stats "$STATS_COL" )
fi

if [[ -n "$OUTPUT" ]]; then
  PERL_CMD+=( --emit )
fi

# Uruchomienie Perla
if [[ -n "$OUTPUT" ]]; then
  "${PERL_CMD[@]}" > "$OUTPUT" || die "Błąd przetwarzania"
  log_info "Zapisano wynik do $OUTPUT"
else
  "${PERL_CMD[@]}" >/dev/null || die "Błąd przetwarzania"
fi
