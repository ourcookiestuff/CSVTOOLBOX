package CSV::Cleaner;

use strict;
use warnings;

use Text::CSV;

# Konstruktor obiektu:
# Tworzy nowy obiekt parsera CSV.
sub new {
    my ($class, %opts) = @_;
    my $self = {
        delimiter => (defined $opts{delimiter} ? $opts{delimiter} : ","),
        line_number => 0,
        skipped_lines => 0,
    };
    return bless $self, $class;
}

# Getter separatora CSV
sub delimiter {
    my ($self) = @_;
    return $self->{delimiter};
}

# Parsowanie pojedynczej linii CSV
sub parse_csv_line {
    my ($self, $line) = @_;

    $self->{line_number}++;

    my $csv = Text::CSV->new({
        binary => 1,
        sep_char => $self->{delimiter},
        auto_diag => 0,
    });

    # Jeśli linia CSV jest niepoprawna – pomijamy ją
    if (!$csv->parse($line)) {
        $self->{skipped_lines}++;
        return ();
    }

    my @fields = $csv->fields();

    # Usunięcie nadmiarowych spacji z pól
    @fields = map { _trim($_) } @fields;

    return @fields;
}

# Składanie pól w linię CSV
sub join_csv {
    my ($self, @fields) = @_;

    my $csv = Text::CSV->new({
        binary => 1,
        sep_char => $self->{delimiter},
        eol => '',
        always_quote => 0,
    });

    $csv->combine(@fields);
    return $csv->string();
}

# Statystyki działania parsera
sub stats {
    my ($self) = @_;
    return {
        parsed_lines => $self->{line_number},
        skipped_lines => $self->{skipped_lines},
    };
}

sub _trim {
    my ($s) = @_;
    return '' if !defined $s;
    $s =~ s/^\s+//;
    $s =~ s/\s+$//;
    return $s;
}

1;
