=============================================================================
                              CSV TOOL
              Narzędzie do analizy i przetwarzania plików CSV
                           Jakub Dziurka
=============================================================================

STRUKTURA PROJEKTU
    csv_tool.sh           - główny skrypt (Bash)
    bash_lib.sh           - funkcje pomocnicze (Bash)
    csv_analyze.pl        - silnik przetwarzania (Perl)
    lib/CSV/Cleaner.pm    - parser CSV
    lib/CSV/Validator.pm  - walidacja i filtrowanie
    lib/CSV/Stats.pm      - statystyki numeryczne

UŻYCIE
    csv_tool.sh -i PLIK [OPCJE]

OPCJE
    -i PLIK      Plik wejściowy CSV (WYMAGANY)
    -o PLIK      Plik wyjściowy CSV
    -c KOLUMNY   Wybór kolumn (np. "name,age" lub "1,3,5")
    -f WYRAŻENIE Filtr (np. "age>25", można podać wiele razy)
    -s KOLUMNA   Oblicz statystyki dla kolumny
    -d ZNAK      Separator CSV (domyślnie: ,)
    -p N         Podgląd pierwszych N linii
    -h           Pomoc

OPERATORY FILTRÓW
    =, ==       Równość (city=Warszawa)
    !=          Nierówność (status!=active)
    >, >=       Większe (age>25, salary>=5000)
    <, <=       Mniejsze (price<100)
    ~           Regex (city~^War)

PRZYKŁADY

    1. Podstawowe filtrowanie:
       csv_tool.sh -i dane.csv -f "age>25" -o wynik.csv

    2. Wybór kolumn:
       csv_tool.sh -i dane.csv -c "name,age,city" -o wynik.csv

    3. Wiele filtrów:
       csv_tool.sh -i dane.csv -f "city=Warszawa" -f "age>30" -o wynik.csv

    4. Statystyki:
       csv_tool.sh -i dane.csv -s salary
       Wynik: min, max, średnia, mediana, odchylenie standardowe

    5. Regex:
       csv_tool.sh -i dane.csv -f "email~gmail" -o wynik.csv

    6. Własny separator:
       csv_tool.sh -i dane.csv -d ";" -o wynik.csv

    7. Podgląd:
       csv_tool.sh -i dane.csv -p 10

JAK TO DZIAŁA
    1. csv_tool.sh parsuje argumenty i waliduje wejście
    2. Wywołuje csv_analyze.pl z odpowiednimi parametrami
    3. csv_analyze.pl przetwarza CSV:
       - Cleaner.pm: bezpieczne parsowanie CSV
       - Validator.pm: sprawdzanie i filtrowanie
       - Stats.pm: obliczenia statystyczne
    4. Wynik zapisywany do pliku lub wyświetlany

=============================================================================