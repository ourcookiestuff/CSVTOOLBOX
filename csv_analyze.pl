#!/usr/bin/env perl
use strict;
use warnings;

use FindBin;
use lib "$FindBin::Bin/lib";

use CSV::Cleaner;
use CSV::Validator;
use CSV::Stats;

use Getopt::Long qw(GetOptions);

my ($input, $stats_col, $columns_raw, $delimiter);
my @filters;
my $emit = 0;
my $help = 0;

$delimiter = ",";

sub print_help {
    print <<'EOF';
Użycie: csv_analyze.pl --input PLIK [OPCJE]

Opcje:
  --input PLIK        plik CSV wejściowy (wymagany)
  --delimiter ZNAK    znak separatora kolumn (domyślnie: ,)
  --columns LISTA     kolumny do zachowania (nazwy lub numery, oddzielone przecinkami)
  --filter WYRAZ      wyrażenie filtrujące (można podać wiele razy)
  --stats KOLUMNA     oblicz statystyki dla numerycznych wartości w kolumnie
  --emit              wypisz przefiltrowany CSV na STDOUT
  -h, --help          pokaż tę pomoc i zakończ program

Składnia wyrażeń filtrujących:
  kolumna OPERATOR wartość

Gdzie OPERATOR to jeden z operatorów:
  =   ==   !=   >   >=   <   <=   ~ 

Przykłady:
  --filter "age>20"
  --filter "city~Warsz"     (dopasowanie wyrażeniem regularnym)

Uwagi:
  - Parsowanie CSV używa modułu Text::CSV.
  - Nagłówek oraz długości wierszy są walidowane.
    Niepoprawne wiersze są pomijane z ostrzeżeniem.
EOF
}

# Parsowanie argumentów wiersza poleceń
GetOptions(
    "input=s" => \$input,
    "delimiter=s" => \$delimiter,
    "columns=s" => \$columns_raw,
    "filter=s@" => \@filters,
    "stats=s" => \$stats_col,
    "emit!" => \$emit,
    "help|h!" => \$help,
) or do {
    print_help();
    exit 2;
};

# Obsługa --help
if ($help) {
    print_help();
    exit 0;
}

# Walidacja argumentów
if (!defined $input || $input eq '') {
    warn "BŁĄD: wymagany parametr --input\n";
    print_help();
    exit 2;
}

if (length($delimiter) != 1) {
    warn "BŁĄD: --delimiter musi być pojedynczym znakiem\n";
    exit 2;
}

# Otwarcie pliku CSV
open my $fh, "<", $input or do {
    warn "BŁĄD: nie można otworzyć pliku '$input': $!\n";
    exit 1;
};

# Inicjalizacja obiektów roboczych
my $cleaner = CSV::Cleaner->new(delimiter => $delimiter);
my $validator = CSV::Validator->new();
my $stats = CSV::Stats->new();

# Wczytanie nagłówka CSV
my $header = <$fh>;
if (!defined $header) {
    warn "BŁĄD: pusty plik\n";
    exit 1;
}
chomp $header;

# Parsowanie nagłówka do listy kolumn
my @cols = $cleaner->parse_csv_line($header);

# Zapamiętanie struktury CSV
$validator->set_expected_columns(\@cols);
$validator->validate_header(\@cols);

# Przygotowanie wyboru kolumn
my @keep_idx = $validator->resolve_columns($columns_raw, \@cols);

# Kompilacja filtrów do postaci wewnętrznej
my @compiled_filters = $validator->compile_filters(\@filters, \@cols);

# Jeśli emitujemy CSV — wypisz nagłówek
if ($emit) {
    my @out_cols = @cols[@keep_idx];
    print $cleaner->join_csv(@out_cols) . "\n";
}

# Przetwarzanie wierszy danych
my $line_no = 1;
while (my $line = <$fh>) {
    $line_no++;
    chomp $line;
    next if $line =~ /^\s*$/; # Pomijamy puste linie

    # Parsowanie CSV (uwzględnia cudzysłowy)
    my @vals = $cleaner->parse_csv_line($line);

    # Walidacja liczby kolumn
    my $row_ok = $validator->validate_row_array(\@vals, $line_no);
    next if !$row_ok;

    # Zamiana wiersza na hash: kolumna => wartość
    my %row;
    @row{@cols} = @vals;

    # Zastosowanie filtrów
    next if !$validator->passes_filters(\%row, \@compiled_filters);

    # Zbieranie statystyk
    if (defined $stats_col && $stats_col ne '') {
        $stats->add(\%row, $stats_col);
    }

    # Wypisanie CSV (jeśli --emit)
    if ($emit) {
        my @out = @row{@cols[@keep_idx]};
        print $cleaner->join_csv(@out) . "\n";
    }
}

close $fh;

# Wypisanie statystyk
if (defined $stats_col && $stats_col ne '') {
    my $result = $stats->compute($stats_col);
    print STDERR "Statystyki dla '$stats_col':\n";
    print STDERR "  Liczba:    $result->{count}\n";
    print STDERR "  Min:       $result->{min}\n";
    print STDERR "  Max:       $result->{max}\n";
    print STDERR "  Średnia:   $result->{avg}\n";
    print STDERR "  Mediana:   $result->{median}\n";
    print STDERR "  Odch.std:  $result->{stddev}\n";
}

# Statystyki walidacji CSV
my $s = $validator->stats();
print STDERR "Walidacja:\n";
print STDERR "  Wiersze ogółem:      $s->{rows_total}\n";
print STDERR "  Wiersze OK:          $s->{rows_ok}\n";
print STDERR "  Wiersze pominięte:   $s->{rows_skipped}\n";
print STDERR "  Kolumny w nagłówku:  $s->{header_cols}\n";
