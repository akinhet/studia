#set page(paper: "a4", margin: (x: 20mm, y: 17mm), numbering: "1")
#set text(font: "Libertinus Serif", size: 10.5pt, lang: "pl")
#set par(justify: true, leading: 0.6em)
#set heading(numbering: "1.1")
#set figure.caption(separator: [ — ])
#set table(inset: 5pt, stroke: 0.45pt + luma(180))

// Uzupełnij dane autora przed oddaniem.
#let autor = "Piotr Zieniewicz"
#let indeks = "283961"

#align(center)[
  #text(size: 12pt)[Algorytmy optymalizacji dyskretnej]
  #v(3mm)
  #text(size: 17pt, weight: "bold")[Laboratorium 3 — Porównanie implementacji algorytmu Dijkstry]
  #v(2mm)
  #autor, #indeks
]

= Cel zadania
Celem zadania było zaimplementowanie i porównanie trzech wariantów algorytmu Dijkstry dla grafów skierowanych o nieujemnych całkowitych kosztach łuków: wariantu z kopcem binarnym, algorytmu Diala oraz wariantu wykorzystującego kopiec radix heap. Badano wpływ rozmiaru grafu, zakresu kosztów i rodzaju grafu na czas wyznaczania najkrótszych ścieżek.

= Implementacja algorytmów
Programy napisano w języku Go. Graf reprezentowany jest przez listy sąsiedztwa, a odległości przez tablicę liczb całkowitych. We wszystkich wariantach wykonywana jest relaksacja łuków: jeżeli $d(u) + c(u,v) < d(v)$, aktualizowana jest odległość $d(v)$ i priorytet wierzchołka $v$. Algorytmy różnią się strukturą kolejki priorytetowej. W trybie SS obliczane są odległości do wszystkich osiągalnych wierzchołków, natomiast w trybie P2P obliczenia można zakończyć po pobraniu wierzchołka docelowego z kolejki.

== Kopiec binarny
Kolejkę zaimplementowano przy użyciu biblioteki `container/heap`. Każdy element przechowuje identyfikator wierzchołka, odległość i pozycję w kopcu. Zmniejszenie priorytetu następuje przez `heap.Fix`, dzięki czemu nie ma potrzeby umieszczania w kolejce wielu kopii tego samego wierzchołka. Operacje `heap.Push`, `heap.Pop` i `heap.Fix` mają złożoność $O(log n)$ (dokumentacja, poz. 2), a inicjalizacja tablicy odległości — $O(n)$.

== Algorytm Diala
W wersji podstawowej kolejka składa się z $C+1$ cyklicznych kubełków, gdzie $C$ jest maksymalnym kosztem łuku. Wierzchołek o odległości $d$ trafia do kubełka o indeksie $d "mod" (C+1)$. Listy dwukierunkowe umożliwiają usuwanie i przenoszenie elementów w czasie $O(1)$. Wskaźnik bieżącej odległości jest zwiększany, aż zostanie znaleziony niepusty kubełek.

Duży zakres kosztów powodował problemy z pamięcią: tablica `list.List` przy $C = 4^15$ wymaga około 48 GiB. W toku prac zastosowano także wariant oszczędzający pamięć, przechowujący wyłącznie niepuste kubełki w mapie i listy w tablicach `prev` oraz `next`. Zachowuje on liniowe przeszukiwanie odległości, ale zamienia odwołania do tablicy na wyszukiwanie w mapie, co zwiększa koszt pojedynczego kroku. Wykresy nie identyfikują jednoznacznie wersji programu użytej w ostatecznych pomiarach.

== Radix heap
Kopiec składa się z 65 kubełków dla kluczy 64-bitowych. Numer kubełka wyznacza liczba bitów potrzebnych do zapisania wyniku XOR klucza z ostatnią pobraną minimalną wartością (`bits.Len64`). Po opróżnieniu kubełka zerowego wyszukiwany jest pierwszy niepusty kubełek, wyznaczane jest jego minimum, a elementy są rozdzielane ponownie do kubełków o mniejszych indeksach. Zmniejszenie klucza odbywa się przez usunięcie elementu z poprzedniego kubełka i wstawienie go do nowego. Przechowywanie pozycji elementu umożliwia usuwanie przez zamianę z ostatnim elementem tablicy.

#pagebreak()

== Złożoność obliczeniowa
Niech $n$ oznacza liczbę wierzchołków, $m$ liczbę łuków, $C$ maksymalny koszt łuku, a $D$ największą skończoną odległość od danego źródła. Niech $U$ będzie górnym ograniczeniem kluczy trafiających do kolejki, np. $n C$. Poniżej podano złożoności dla obliczeń SS. Pamięć grafu $O(n+m)$ jest wspólna dla wszystkich wariantów i nie została uwzględniona w kolumnie pamięci pomocniczej.

#table(
  columns: (1.5fr, 1fr, 1fr, 1.7fr, 1fr),
  align: (left, center, center, center, center),
  table.header([*Wariant*], [*Wstawienie*], [*Zmiana klucza*], [*Czas całkowity*], [*Pamięć*]),
  [Kopiec binarny], [$O(log n)$], [$O(log n)$], [$O((n+m) log n)$], [$O(n)$],
  [Dial — tablica], [$O(1)$], [$O(1)$], [$O(n+m+C+D)$], [$O(n+C)$],
  [Dial — mapa], [$O(1)$], [$O(1)$], [$O(n+m+D)$], [$O(n)$],
  [Radix heap], [$O(1)$], [$O(1)$], [$O(m+n log(U+2))$], [$O(n)$],
)
// #text(size: 9pt)[† Dla mapy — złożoność oczekiwana; dla tablic dynamicznych radix heap — amortyzowana. Pamięć radix heap podano dla stałej liczby 65 kubełków.]

Dla algorytmu Diala zachodzi $D <= (n-1) C$, zatem jego pesymistyczna złożoność czasowa wynosi $O(n+m+n C)$. W przypadku radix heap każda redystrybucja przesuwa elementy do kubełków o niższym indeksie. W analizowanej implementacji daje to amortyzowany koszt pobrania minimum $O(log(U+2))$. W szczególności nie występuje liniowe przeszukiwanie wszystkich kolejnych wartości odległości.
/*
= Metodyka eksperymentów
Wykorzystano grafy z zestawu 9th DIMACS Implementation Challenge — Shortest Paths. Zakres badanych parametrów wynika ze specyfikacji rodzin grafów (poz. 1). W grafach Random4 liczba łuków wynosi $m = 4n$. Grafy Long są wydłużonymi siatkami o jednym wymiarze równym 16, natomiast Square mają wymiary zbliżone do pierwiastka z liczby wierzchołków.

#table(
  columns: (1.3fr, 1.7fr, 1.6fr),
  align: (left, center, center),
  table.header([*Rodzina*], [*Liczba wierzchołków*], [*Zakres kosztów*]),
  [Random4-n], [$n = 2^i$, $i=10,...,21$], [$C=n$],
  [Random4-C], [$n=2^20$], [$C=4^i$, $i=0,...,15$],
  [Long-n], [$n = 2^i$, $i=10,...,21$], [$C=n$],
  [Long-C], [$n=2^20$], [$C=4^i$, $i=0,...,15$],
  [Square-n], [$n' = 2^i$, $i=10,...,21$], [$C=n$],
  [Square-C], [$n'=2^20$], [$C=4^i$, $i=0,...,15$],
  [USA-road-d.USA], [Jeden graf drogowy], [Koszty odległości],
)
W rodzinach Square parametr $n'$ oznacza docelową liczbę wierzchołków; rzeczywista liczba może być nieco mniejsza.

Dla każdej instancji mierzono czas obliczeń od źródła o indeksie 1 oraz średni czas dla pięciu wierzchołków wybranych jednostajnie losowo. Skrypt testowy generuje wspólne pliki zapytań dla wszystkich algorytmów (domyślne ziarno 42). Czas SS jest mierzony po wczytaniu grafu, z uwzględnieniem inicjalizacji struktur algorytmu, ale bez zapisu pliku wynikowego. Domyślny limit czasu wynosi 600 s na wywołanie programu. Na wykresach zastosowano skale logarytmiczne; brak punktu oznacza brak dostępnego poprawnego pomiaru, a nie czas równy zero. Bez plików z logami nie można rozstrzygnąć, czy dany brak wynika z przekroczenia czasu, pamięci czy innej przyczyny.

*/
#let wykresy(family) = {
  figure(image("results/plots/" + family + ".single.svg", width: 79%), caption: [#family — źródło o najmniejszym indeksie.])
  figure(image("results/plots/" + family + ".random5.svg", width: 79%), caption: [#family — średnia dla pięciu losowych źródeł.])
}

#pagebreak()
= Wyniki eksperymentów — czas obliczeń
== Rodzina Random4-n
#wykresy("Random4-n")
*Obserwacje:*
- Czas działania wszystkich trzech algorytmów rośnie wraz z liczbą wierzchołków; krzywe mają zbliżone nachylenie w skali logarytmicznej.
- Dla większych instancji Dial i radix heap uzyskują niższe czasy niż kopiec binarny. Wszystkie trzy serie obejmują cały badany zakres.

#pagebreak()
== Rodzina Random4-C
#wykresy("Random4-C")
*Obserwacje:*
- Czasy kopca binarnego i radix heap zwiększają się początkowo, a następnie stabilizują. Radix heap jest szybszy od kopca binarnego w całym badanym zakresie.
- Dial dla mniejszych kosztów osiąga czasy zbliżone do radix heap. Przy dużych kosztach jego czas gwałtownie wzrasta; brakuje pomiarów dla ostatnich wartości $C$.

#pagebreak()
== Rodzina Long-n
#wykresy("Long-n")
*Obserwacje:*
- Wraz ze wzrostem $n$ czas Diala rośnie zdecydowanie szybciej niż czasy pozostałych wariantów. Dla największych instancji różnica sięga ponad dwóch rzędów wielkości.
- Kopiec binarny i radix heap osiągają zbliżone czasy. Dla Diala brakuje ostatniego punktu w serii pięciu źródeł.

#pagebreak()
== Rodzina Long-C
#wykresy("Long-C")
*Obserwacje:*
- Przy stałej liczbie wierzchołków czasy kopca binarnego i radix heap pozostają niemal stałe, zwykle rzędu kilkuset milisekund.
- Dla Diala wzrost kosztów powoduje wzrost czasu o kilka rzędów wielkości. Brak kolejnych punktów występuje wcześniej niż w pozostałych rodzinach z rosnącym $C$.

#pagebreak()
== Rodzina Square-n
#wykresy("Square-n")
*Obserwacje:*
- Wszystkie warianty wykazują wzrost czasu wraz z liczbą wierzchołków. Dla dużych instancji czasy kopca binarnego i radix heap są bardzo podobne.
- Dial jest wolniejszy od pozostałych wariantów, szczególnie dla największych grafów. Różnica jest jednak mniejsza niż dla wydłużonej siatki Long-n.

#pagebreak()
== Rodzina Square-C
#wykresy("Square-C")
*Obserwacje:*
- Kopiec binarny i radix heap wykazują niewielką zależność czasu od maksymalnego kosztu łuku; dla dużych $C$ ich wyniki niemal się pokrywają.
- Dial początkowo osiąga krótsze czasy, lecz po przekroczeniu pewnego zakresu kosztów jego czas szybko rośnie. Dla najwyższych wartości parametru brakuje pomiarów.

#pagebreak()
== Rodzina USA-road-d
#wykresy("USA-road-d")
*Obserwacje:*
- W obu testach na grafie drogowym najkrótszy czas uzyskał Dial, następnie radix heap, a najdłuższy — kopiec binarny.
- Dla każdego algorytmu średnia dla pięciu źródeł jest niższa od czasu dla źródła 1. Różnice pokazują wpływ wyboru źródła. Jeden rozmiar grafu nie pozwala ocenić skalowania tej rodziny.

#pagebreak()
= Wyniki eksperymentów — długości najkrótszych ścieżek (P2P)
Dla największej instancji każdej rodziny wymagane jest wyznaczenie odległości dla pary $(1,n)$ oraz czterech innych losowych par, identycznych we wszystkich implementacjach. Zestawienie ma umożliwić porównanie zgodności wyników algorytmów.

// Zastąp dołączony plik p2p.csv plikiem results/p2p.csv ze skryptu benchmark.py.
// Format: family,param,graph,source,target,dijkstra,dial,radixheap
#let p2p = csv("results/p2p.csv").slice(1)
#let families = ("Random4-n", "Random4-C", "Long-n", "Long-C", "Square-n", "Square-C", "USA-road-d")
#if p2p.len() == 0 [
  *Brak danych P2P.* Dostarczone wyniki zawierają wyłącznie wykresy czasów SS. Nie można z nich odtworzyć indeksów losowych par ani długości ścieżek. Wymagane tabele zostaną wygenerowane po uzupełnieniu pliku `p2p.csv` rzeczywistymi wynikami.
] else {
  for family in families {
    let rows = p2p.filter(row => row.at(0) == family)
    heading(level: 2, family)
    if rows.len() == 0 [Brak wyników dla tej rodziny.] else {
      [Instancja: #(rows.first().at(2)).]
      table(
        columns: (1fr, 1fr, 1.3fr, 1.3fr, 1.3fr),
        align: center,
        table.header([*$s$*], [*$t$*], [*Kopiec binarny*], [*Dial*], [*Radix heap*]),
        ..rows.map(row => row.slice(3, 8)).flatten(),
      )
      if rows.len() != 5 [Uwaga: liczba dostępnych par różni się od wymaganych pięciu.]
    }
  }
  // [Oznaczenia: `-1` — brak ścieżki (zgodnie z konwencją programu); `timeout`, `error` lub `missing` — brak poprawnego wyniku obliczeń.]
}

= Wnioski
- *Wpływ zakresu kosztów.* Zależność czasu algorytmu Diala od wartości odległości ma istotne znaczenie praktyczne. Wzrost $C$ przy stałym rozmiarze grafu powoduje szybki wzrost liczby pustych kubełków lub kolejnych odległości, które trzeba sprawdzić. Kopiec binarny i radix heap są znacznie mniej wrażliwe na ten parametr, co potwierdzają wyniki rodzin z przyrostkiem C.
- *Wpływ topologii grafu.* Sama liczba wierzchołków i maksymalny koszt łuku nie wystarczają do przewidzenia czasu obliczeń. W wydłużonej siatce Long najkrótsze ścieżki mogą zawierać wiele łuków, przez co zakres przeszukiwanych odległości jest duży. Jest to spójne ze znacznie gorszym zachowaniem Diala dla Long-n i Long-C niż dla grafów losowych lub siatek kwadratowych.
- *Dobór struktury kolejki.* Kopiec binarny jest rozwiązaniem uniwersalnym i stabilnym. Radix heap wykorzystuje całkowitość oraz monotoniczność kluczy i w grafach losowych uzyskuje wyraźną przewagę, lecz w siatkach korzyść ta jest niewielka. Koszt redystrybucji i rozmiar aktywnej kolejki wpływają na rzeczywisty czas działania, dlatego sama złożoność asymptotyczna nie przesądza o wyniku.
- *Kompromis czas–pamięć.* Dial może być konkurencyjny dla ograniczonego zakresu odległości, czego przykładem są wyniki grafu drogowego. Zastąpienie tablicy kubełków mapą ogranicza zużycie pamięci, ale nie eliminuje liniowego przeszukiwania odległości, a dodatkowo zwiększa koszt dostępu do kubełka. Porównując czasy, należy uwzględniać wersję implementacji, a nie wyłącznie nazwę algorytmu.
- *Ograniczenia eksperymentu.* Średnia dla pięciu źródeł zmniejsza zależność pomiaru od pojedynczego wyboru wierzchołka, ale nie zastępuje wielokrotnych pomiarów i analizy rozrzutu. Brak części wyników Diala ogranicza porównanie dla dużych kosztów. Same wykresy czasowe nie stanowią również potwierdzenia zgodności obliczonych odległości — do tego służy zestawienie P2P.

// = Źródła
// #text(size: 9pt)[
//   1. 9th DIMACS Implementation Challenge — Shortest Paths, dokumentacja rodzin grafów (`families.pdf`); treść zadania AOD, Laboratorium 3 (2026/27).
//   2. Go, dokumentacja pakietu `container/heap`: #link("https://pkg.go.dev/container/heap")[pkg.go.dev/container/heap].
//   3. Własne wyniki eksperymentów — 14 wykresów SS dla siedmiu rodzin grafów.
// ]
