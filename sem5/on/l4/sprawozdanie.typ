#set page(paper: "a4", margin: (top: 17mm, bottom: 18mm, left: 19mm, right: 19mm), numbering: "1")
#set text(size: 10pt, lang: "pl")
#set par(justify: true, leading: 0.45em)
#set heading(numbering: none)
#set figure(numbering: none)

#let wykres(nazwa, szer: 100%) = image("wykresy/" + nazwa + ".svg", width: szer)
#let trzy(prefix) = grid(
  columns: (1fr, 1fr),
  gutter: 3mm,
  wykres(prefix + "_n5"), wykres(prefix + "_n10"),
  grid.cell(colspan: 2, align(center, wykres(prefix + "_n15", szer: 49%))),
)

#align(center)[
  = Sprawozdanie do listy nr. 4 z kursu Obliczenia Naukowe
  ==== Piotr Zieniewicz 283961
]

= Zadanie 1 — ilorazy różnicowe

== Implementacja

Funkcja `ilorazyRoznicowe` wykorzystuje rekurencję przedstawioną na wykładzie nr 6. Początkowo $d_i = f(x_i)$, a dla kolejnych rzędów $k=1,...,n$ wykonywana jest aktualizacja

$ d_i <- (d_i-d_(i-1))/(x_i-x_(i-k)), quad i=n,n-1,...,k. $

Indeksy są tutaj matematyczne (od zera). Przetwarzanie od końca zachowuje wartości z poprzedniego rzędu potrzebne do obliczeń. Po zakończeniu $d_i=f[x_0,...,x_i]$. Liczba aktualizacji wynosi $n(n+1)/2$, stąd czas $O(n^2)$ i pamięć $O(n)$ na wektor wynikowy.

= Zadanie 2 — wartość wielomianu Newtona

== Implementacja

Funkcja `warNewton` oblicza wartość wielomianu w punkcie $t$ za pomocą uogólnionego schematu Hornera. Dla $c_i=f[x_0,...,x_i]$ przyjmujemy $w=c_n$, a następnie

$ w <- c_i+(t-x_i)w, quad i=n-1,...,0. $

Otrzymujemy $w=N_n(t)$ po $n$ krokach, czyli w czasie $O(n)$ i przy stałej dodatkowej pamięci. Nie są potrzebne jawne potęgi ani osobne iloczyny czynników.

= Zadanie 3 — postać naturalna wielomianu

== Implementacja

Przekształcenie opiera się na tej samej postaci zagnieżdżonej co w zadaniu 2, ale zamiast wartości liczbowej rozwijany jest wielomian. Niech $Q_n(t)=c_n$ oraz

$ Q_i(t)=c_i+(t-x_i)Q_(i+1)(t), quad i=n-1,...,0. $

Wówczas $Q_0=N_n$. Wektor $a$ inicjalizujemy kopią współczynników $c$. Przed krokiem $i$ elementy $a_(i+1),...,a_n$ są współczynnikami $Q_(i+1)$ w kolejności rosnących potęg, a $a_i=c_i$. Rozwinięcie iloczynu przez $(t-x_i)$ prowadzi do aktualizacji

$ a_j <- a_j-x_i a_(j+1), quad j=i,i+1,...,n-1. $

Wewnętrzna pętla biegnie rosnąco, aby $a_(j+1)$ nie było jeszcze nadpisane. Współczynnik najwyższej potęgi $a_n$ pozostaje bez zmian. Po ostatnim kroku $a_j$ odpowiada potędze $t^j$. W kroku $i$ wykonuje się $n-i$ mnożeń i tyle samo odejmowań, łącznie po $n(n+1)/2$ każdego rodzaju. Zatem czas wynosi $O(n^2)$, a pamięć $O(n)$ na wynik (poza nim $O(1)$).

== Przykład kontrolny (zadania 1–3)

Dla $x=(0,1,2)$ i wartości $(3,6,11)$ oczekiwane wyniki to $c=(3,3,1)$, $N_2(1.5)=8.25$ i $a=(3,2,1)$. Jest to przypadek zawarty w skrypcie `testy.jl`; podane wartości wynikają bezpośrednio z wielomianu $t^2+2t+3$.

#pagebreak()
= Zadanie 4 — interpolacja i wizualizacja

Funkcja `rysujNnfx` wyznacza $n+1$ węzłów równoodległych $x_k=a+k(b-a)/n$ (dla $n>0$) lub węzłów Czebyszewa

$ x_k=(a+b)/2+(b-a)/2 cos((2k+1)pi/(2(n+1))), quad k=0,...,n. $

Ilorazy różnicowe obliczane są raz, a wielomian oceniany jest schematem z zadania 2 w 2001 punktach przedziału. Koszt obliczeń interpolacyjnych wynosi $O(n^2+m n)$ dla $m$ punktów wykresu (przy stałym koszcie obliczenia $f$ i $n>=1$). Nie wyznaczamy postaci naturalnej.

= Zadanie 5 — interpolacja w węzłach równoodległych

== Wyniki — podpunkt a

Dla funkcji $f(x)=e^x$ na $[0,1]$ wykonano interpolację dla $n=5,10,15$.

#figure(
  trzy("z5a"),
  caption: [Rys. 1. Interpolacja funkcji $e^x$ dla trzech stopni wielomianu.],
)

== Obserwacje — podpunkt a

Już dla $n=5$ krzywa interpolacyjna pokrywa się wizualnie z funkcją. Przy $n=10$ i $n=15$ nie widać dodatkowej poprawy w skali wykresu ani oscylacji przy końcach przedziału. Nie oznacza to, że błąd jest dokładnie równy zeru.

== Wnioski — podpunkt a

- *Znaczenie regularności funkcji i przedziału:* Dla funkcji wykładniczej na krótkim przedziale błąd interpolacji szybko maleje. We wzorze z wykładu nr 6 pochodne $e^x$ są ograniczone przez $e$, a każdy czynnik $|x-x_i|$ jest nie większy od 1. W tym przypadku już niewielki stopień wielomianu daje bardzo dobre przybliżenie.

#pagebreak()
= Zadanie 5 — ciąg dalszy

== Wyniki — podpunkt b

Dla funkcji $f(x)=x^2 sin x$ na $[-1,1]$ zastosowano te same stopnie i rodzaj węzłów.

#figure(
  trzy("z5b"),
  caption: [Rys. 2. Interpolacja funkcji $x^2 sin x$ dla trzech stopni wielomianu.],
)

Poniżej zestawiono dodatkowo przybliżone maksymalne błędy na siatce 2001 punktów. Wartości odtworzono numerycznie w `Float64` równoważnym algorytmem, niezależnie od dostarczonych wykresów; ostatnie cyfry mogą różnić się od wyników Julii.

#table(
  columns: (0.65fr, 1.4fr, 1.4fr),
  inset: (x: 4pt, y: 3pt), stroke: 0.4pt + luma(180),
  [*$n$*], [*$e^x$*], [*$x^2 sin x$*],
  [5], [2.66e-6], [4.78e-4],
  [10], [1.80e-13], [2.29e-8],
  [15], [$approx 10^(-14)$], [$approx 10^(-15)$],
)

== Obserwacje — podpunkt b

Dla wszystkich stopni wielomian dobrze odwzorowuje kształt funkcji, w tym wypłaszczenie w otoczeniu zera. Dla $n=5$ błąd jest większy niż dla $e^x$, choć na wykresie również trudno odróżnić krzywe. Zestawienie błędów pokazuje wyraźną poprawę przy zwiększaniu stopnia dla obu funkcji.

== Wnioski — zadanie 5

- *Stopień wielomianu a dokładność:* Dla badanych funkcji gładkich zwiększanie liczby węzłów jest skuteczne. Nie należy jednak uogólniać tej zależności na dowolną funkcję i przedział, co pokazuje zadanie 6.
- *Ocena dokładności:* Nakładanie się krzywych nie pozwala ocenić małych błędów. Warto uzupełnić analizę wykresu błędem maksymalnym na gęstej siatce. Przy błędach rzędu precyzji `Float64` istotny staje się wpływ zaokrągleń.

#pagebreak()
= Zadanie 6 — wpływ doboru węzłów

== Wyniki — podpunkt a: $f(x)=|x|$

#figure(
  stack(dir: ttb, spacing: 1mm,
    wykres("z6a_n5", szer: 88%),
    wykres("z6a_n10", szer: 88%),
    wykres("z6a_n15", szer: 88%),
  ),
  caption: [Rys. 3. Interpolacja na $[-1,1]$ — węzły równoodległe (lewa strona) i Czebyszewa (prawa strona).],
)

== Obserwacje

Dla $n=5$ oba wielomiany zaokrąglają załamanie funkcji przy zerze. Dla $n=10$ i $n=15$ węzły równoodległe powodują silne oscylacje przy końcach przedziału, nieco mniejsze dla $n=15$ niż dla $n=10$. Węzły Czebyszewa wyraźnie ograniczają te oscylacje; zauważalny błąd pozostaje w otoczeniu zera. Przy $n=10$ zero jest węzłem, a przy $n=5,15$ nie jest.

== Wnioski

- *Brak gładkości funkcji:* Wielomian jest różniczkowalny, więc nie odtwarza ostrego załamania funkcji $|x|$. Ponieważ $f$ nie jest różniczkowalna w zerze, nie można wprost stosować wzoru na błąd wymagającego $f in C^(n+1)$.
- *Rozkład węzłów:* Zagęszczenie węzłów Czebyszewa przy brzegach ogranicza oscylacje, ale nie gwarantuje najmniejszego rzeczywistego błędu dla każdego stopnia. Nie obserwujemy monotonicznej poprawy dla węzłów równoodległych.

#pagebreak()
= Zadanie 6 — ciąg dalszy

== Wyniki — podpunkt b: $f(x)=1/(1+x^2)$

#figure(
  stack(dir: ttb, spacing: 1mm,
    wykres("z6b_n5", szer: 88%),
    wykres("z6b_n10", szer: 88%),
    wykres("z6b_n15", szer: 88%),
  ),
  caption: [Rys. 4. Interpolacja na $[-5,5]$ — węzły równoodległe (lewa strona) i Czebyszewa (prawa strona).],
)

== Obserwacje

Dla $n=5$ oba wielomiany zaniżają maksimum funkcji, silniej dla węzłów Czebyszewa. Dla $n=10$ i $n=15$ węzły równoodległe lepiej odtwarzają środek przedziału, ale powodują duże oscylacje przy brzegach, których amplituda rośnie. Dla węzłów Czebyszewa przy $n=15$ krzywe są już bliskie na całym przedziale.

== Wnioski

- *Zjawisko Rungego:* Nawet funkcja analityczna może być źle przybliżana przy brzegach, mimo zwiększania stopnia interpolacji. Zgodnie z wykładem nr 7 (slajd 4) wpływa na to wzrost modułu iloczynu $w_(n+1)(x)=product_(i=0)^n(x-x_i)$ między skrajnymi węzłami równoodległymi.
- *Węzły Czebyszewa:* Minimalizują maksimum modułu $w_(n+1)$ na zadanym przedziale (wykład nr 7, slajdy 10–11), a więc ograniczają czynnik zależny od węzłów we wzorze na błąd. Dla funkcji Rungego daje to poprawę przy większych stopniach, nie gwarantując jednak przewagi dla każdego $n$.

#pagebreak()
= Zadanie 7 — wrażliwość na błędy pomiarowe

== Wyniki

Dla $f(x)=sin x$ na $[0,2pi]$ przyjęto wielomian stopnia co najwyżej 10 oraz 11 węzłów równoodległych, zgodnie z numeracją $x_0,...,x_10$. W środkowym węźle $x_5=pi$ dodano $0.5$ do wartości funkcji, pozostawiając pozostałe wartości bez zmian. Przez $N_10$ oznaczamy wielomian pierwotny, a przez $tilde(N)_10$ wielomian po zaburzeniu.

#figure(
  wykres("z7", szer: 93%),
  caption: [Rys. 5. Wpływ zaburzenia w jednym węźle na przebieg wielomianu interpolacyjnego.],
)

== Obserwacje

Wielomian bez zaburzenia jest wizualnie zgodny z sinusem. Po zmianie wartości w $x_5$ krzywa nadal przechodzi przez wszystkie pozostałe węzły, lecz między nimi pojawiają się oscylacje. Największe odchylenia występują przy końcach przedziału, daleko od zaburzonego punktu. Dodatkowe odtworzenie obliczeń na siatce 2001 punktów daje $max |N_10-tilde(N)_10| approx 3.07$, czyli ponad sześciokrotne wzmocnienie zaburzenia $0.5$.

== Wnioski

- *Globalny charakter interpolacji:* Z jednoznaczności wielomianu interpolacyjnego oraz postaci Lagrange'a z wykładu nr 6 wynika, że zmiana wartości w jednym węźle daje różnicę
  $ tilde(N)_10(t)-N_10(t)=0.5 product_(j=0, j != 5)^10 (t-x_j)/(x_5-x_j). $
  Różnica jest zerowa w niezmienionych węzłach, ale może osiągać duże wartości w pozostałej części przedziału. Zaburzenie danych nie jest więc ograniczone do otoczenia błędnego pomiaru.
- *Interpolacja danych empirycznych:* Wymuszanie dokładnego przejścia przez wszystkie pomiary może wzmacniać szum i prowadzić do dużych błędów pomiędzy węzłami, nawet jeśli pozostałe pomiary są poprawne. Dla danych obarczonych błędem warto rozważyć aproksymację zamiast ścisłej interpolacji lub metody odcinkowe o niższym stopniu.
- *Uwarunkowanie a algorytm:* Obserwowane wzmocnienie wynika z wrażliwości samego zadania interpolacji na zaburzenie danych, a nie wyłącznie z błędów arytmetyki zmiennoprzecinkowej. Zmiana postaci wielomianu nie usuwa tej własności.

