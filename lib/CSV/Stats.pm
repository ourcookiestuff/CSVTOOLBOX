package CSV::Stats;

use strict;
use warnings;

# Konstruktor obiektu
# Tworzy nowy obiekt do zbierania statystyk.
sub new {
    my ($class) = @_;
    my $self = {
        data => {},  # nazwa kolumny => tablica wartości liczbowych
    };
    return bless $self, $class;
}

# Dodanie pojedynczej wartości do statystyk
sub add {
    my ($self, $row, $column) = @_;

    # brak kolumny -> nic nie robimy
    return if !defined $column || $column eq '';

    # brak wartości -> pomijamy
    my $val = $row->{$column};
    return if !defined $val;

    # usunięcie białych znaków
    $val =~ s/^\s+//;
    $val =~ s/\s+$//;

    # pusta wartość -> pomijamy
    return if $val eq '';

    # sprawdzamy czy wartość jest liczbą (int lub float)
    return if $val !~ /^-?\d+(?:\.\d+)?$/;

    # dodajemy jako liczbę
    push @{ $self->{data}{$column} }, ($val + 0);
}

# Obliczanie statystyk dla kolumny
sub compute {
    my ($self, $column) = @_;

    my $values = $self->{data}{$column} || [];
    my $n = scalar(@$values);

    if ($n == 0) {
        return {
            count => 0,
            min => 'NA',
            max => 'NA',
            avg => 'NA',
            median => 'NA',
            stddev => 'NA',
        };
    }

    # obliczanie min, max i sumy
    my ($min, $max, $sum) = ($values->[0], $values->[0], 0);
    for my $v (@$values) {
        $min = $v if $v < $min;
        $max = $v if $v > $max;
        $sum += $v;
    }
    my $avg = $sum / $n;

    # obliczanie mediany
    my @sorted = sort { $a <=> $b } @$values;
    my $median;

    if ($n % 2 == 1) {
        $median = $sorted[int($n/2)];
    } else {
        $median = ($sorted[$n/2 - 1] + $sorted[$n/2]) / 2;
    }

    # obliczanie wariancji i odchylenia standardowego
    my $var = 0;
    for my $v (@$values) {
        $var += ($v - $avg) ** 2;
    }
    $var = $var / $n;
    my $stddev = sqrt($var);

    return {
        count => $n,
        min => $min,
        max => $max,
        avg => sprintf("%.6f", $avg),
        median => $median,
        stddev => sprintf("%.6f", $stddev),
    };
}

1;
