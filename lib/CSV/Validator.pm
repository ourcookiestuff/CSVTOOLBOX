package CSV::Validator;

use strict;
use warnings;

# Konstruktor obiektu walidatora CSV
sub new {
    my ($class) = @_;
    my $self = {
        expected_columns => undef, # lista nazw kolumn (nagłówek)
        header_map => {}, # nazwa kolumny -> indeks
        stats => {
            rows_total => 0, # wszystkie wiersze
            rows_ok => 0, # poprawne wiersze
            rows_skipped => 0, # pominięte wiersze
            header_cols => 0, # liczba kolumn w nagłówku
        },
    };
    return bless $self, $class;
}

# Ustawienie oczekiwanych kolumn (nagłówka CSV)
sub set_expected_columns {
    my ($self, $cols) = @_;
    $self->{expected_columns} = $cols;
    $self->{stats}{header_cols} = scalar(@$cols);

    my %map;
    for my $i (0..$#$cols) {
        my $name = $cols->[$i];
        $map{$name} = $i;
    }
    $self->{header_map} = \%map;
}

# Walidacja nagłówka CSV
sub validate_header {
    my ($self, $cols) = @_;
    my %seen;
    for my $c (@$cols) {
        if (!defined $c || $c eq '') {
            warn "UWAGA: pusta nazwa kolumny w nagłówku\n";
        }
        if ($seen{$c}++) {
            warn "UWAGA: zduplikowana nazwa kolumny w nagłówku: '$c'\n";
        }
    }
    return 1;
}

# Walidacja pojedynczego wiersza CSV (tablica wartości)
sub validate_row_array {
    my ($self, $vals, $line_no) = @_;
    $self->{stats}{rows_total}++;

    my $exp = $self->{expected_columns};
    if (!defined $exp) {
        warn "UWAGA: oczekiwane kolumny nie zostały ustawione\n";
        $self->{stats}{rows_skipped}++;
        return 0;
    }

    if (scalar(@$vals) != scalar(@$exp)) {
        warn "UWAGA: linia $line_no: niepoprawna liczba pól (otrzymano " . scalar(@$vals) . ", oczekiwano " . scalar(@$exp) . ")\n";
        $self->{stats}{rows_skipped}++;
        return 0;
    }

    $self->{stats}{rows_ok}++;
    return 1;
}

# Rozwiązywanie wyboru kolumn (-c)
sub resolve_columns {
    my ($self, $columns_raw, $cols) = @_;

    # domyślnie: wszystkie kolumny
    my @keep = (0..$#$cols); 

    return @keep if !defined $columns_raw || $columns_raw eq '';

    my @tokens = split(/\s*,\s*/, $columns_raw);
    @keep = ();

    for my $t (@tokens) {
        next if $t eq '';
        if ($t =~ /^\d+$/) {

            # wybór po indeksie 
            my $idx = $t - 1;
            if ($idx < 0 || $idx > $#$cols) {
                warn "UWAGA: wybrany indeks kolumny poza zakresem: $t\n";
                next;
            }
            push @keep, $idx;
        } 
        # wybór po nazwie kolumny
        else {
            if (!exists $self->{header_map}{$t}) {
                warn "UWAGA: nie znaleziono wybranej kolumny: '$t'\n";
                next;
            }
            push @keep, $self->{header_map}{$t};
        }
    }

    # jeżeli nic poprawnego nie wybrano, zachowujemy wszystko
    if (!@keep) {
        warn "UWAGA: nie wybrano poprawnych kolumn; zachowano wszystkie kolumny\n";
        @keep = (0..$#$cols);
    }

    # usuwanie duplikatów z zachowaniem kolejności
    my %seen;
    @keep = grep { !$seen{$_}++ } @keep;

    return @keep;
}

# Kompilacja filtrów (-f)
sub compile_filters {
    my ($self, $filters, $cols) = @_;
    my @compiled;

    for my $expr (@$filters) {
        next if !defined $expr || $expr eq '';
        my ($col, $op, $val) = $expr =~ /^\s*([^\s<>=!~]+)\s*(==|=|!=|>=|<=|>|<|~)\s*(.*?)\s*$/;
        if (!defined $col) {
            warn "UWAGA: niepoprawne wyrażenie filtrujące: '$expr'\n";
            next;
        }
        if (!exists $self->{header_map}{$col}) {
            warn "UWAGA: nie znaleziono kolumny w filtrze: '$col'\n";
            next;
        }
        push @compiled, { col => $col, op => $op, value => $val };
    }

    return @compiled;
}

# Sprawdzenie czy wiersz przechodzi wszystkie filtry
sub passes_filters {
    my ($self, $row, $filters) = @_;
    for my $f (@$filters) {
        my $col = $f->{col};
        my $op  = $f->{op};
        my $val = $f->{value};

        my $cell = defined $row->{$col} ? $row->{$col} : '';

        if ($op eq '~') {
            return 0 if $cell !~ /$val/;
            next;
        }

        # sprawdzamy czy oba wyglądają jak liczby
        my $is_num = ($cell =~ /^-?\d+(?:\.\d+)?$/ && $val =~ /^-?\d+(?:\.\d+)?$/);

        if ($op eq '=' || $op eq '==') {
            return 0 if $cell ne $val;
        } elsif ($op eq '!=') {
            return 0 if $cell eq $val;
        } elsif ($op eq '>' || $op eq '>=' || $op eq '<' || $op eq '<=') {
            if ($is_num) {
                my $a = $cell + 0;
                my $b = $val + 0;
                return 0 if ($op eq '>'  && !($a >  $b));
                return 0 if ($op eq '>=' && !($a >= $b));
                return 0 if ($op eq '<'  && !($a <  $b));
                return 0 if ($op eq '<=' && !($a <= $b));
            } else {
                # porównanie tekstowe jako fallback
                return 0 if ($op eq '>'  && !($cell gt $val));
                return 0 if ($op eq '>=' && !($cell ge $val));
                return 0 if ($op eq '<'  && !($cell lt $val));
                return 0 if ($op eq '<=' && !($cell le $val));
            }
        } else {
            warn "UWAGA: nieobsługiwany operator '$op'\n";
        }
    }
    return 1;
}

# Zwraca statystyki przetwarzania pliku
sub stats {
    my ($self) = @_;
    return $self->{stats};
}

1;
