= Zadanie 6

== Dowód w pierwszą stronę

Niech $G = (N, Sigma, P, S)$ będzie gramatyką bezkontekstową,
której wszystkie produkcje mają postać

$ A -> w B quad "lub" quad A -> w, $

gdzie $A, B in N$ oraz $w in Sigma^*$.

Skonstruujemy niedeterministyczny automat skończony
$M = (Q, Sigma, delta, S, F)$, gdzie:

- $Q = N union {q_f} union Q_p$, gdzie $Q_p$ jest zbiorem
  dodatkowych stanów pomocniczych,
- $S$ jest stanem początkowym,
- $F = {q_f}$ jest zbiorem stanów akceptujących.

Każdą produkcję postaci $A -> w B$, gdzie
$w = a_1 a_2 dots a_k$, zamieniamy na ścieżkę:

$ A arrow.r^(a_1) q_1 arrow.r^(a_2) dots
  arrow.r^(a_(k-1)) q_(k-1) arrow.r^(a_k) B. $

Analogicznie każdą produkcję postaci $A -> w$ zamieniamy
na ścieżkę kończącą się w stanie akceptującym:

$ A arrow.r^(a_1) q_1 arrow.r^(a_2) dots
  arrow.r^(a_(k-1)) q_(k-1) arrow.r^(a_k) q_f. $

Dla każdej produkcji wprowadzamy osobne stany pomocnicze.
Jeżeli $w = epsilon$, tworzymy odpowiednie przejście
epsilonowe.

Każde zakończone wyprowadzenie słowa w gramatyce $G$
ma postać

$ S => w_1 A_1 => w_1 w_2 A_2 => dots
  => w_1 w_2 dots w_n. $

Z konstrukcji automatu wynika, że odpowiada mu ścieżka
akceptująca

$ S arrow.r^(w_1) A_1 arrow.r^(w_2) A_2
  arrow.r dots arrow.r^(w_n) q_f. $

Analogicznie każdej ścieżce akceptującej w automacie $M$
odpowiada wyprowadzenie słowa w gramatyce $G$.

Zatem

$ L(G) = L(M). $

Ponieważ $M$ jest automatem skończonym, język $L(G)$
jest regularny. $square$


== Dowód w drugą stronę

Załóżmy, że $L$ jest językiem regularnym oraz
$epsilon in.not L$.

Z definicji języka regularnego istnieje deterministyczny
automat skończony

$ M = (Q, Sigma, delta, q_0, F), $

taki że $L(M) = L$.

Skonstruujemy gramatykę bezkontekstową

$ G = (Q, Sigma, P, q_0). $

Każdemu stanowi automatu odpowiada jeden symbol
nieterminalny gramatyki.

Dla każdego przejścia automatu

$ delta(A, a) = B $

dodajemy do zbioru produkcji $P$ produkcję

$ A -> a B. $

Jeżeli dodatkowo $B in F$, dodajemy również produkcję

$ A -> a. $

Rozważmy dowolne niepuste słowo $w = a_1 a_2 dots a_n$.

Automat $M$ akceptuje słowo $w$ wtedy i tylko wtedy,
gdy istnieje ścieżka

$ q_0 arrow.r^(a_1) q_1 arrow.r^(a_2) dots
  arrow.r^(a_n) q_n, $

gdzie $q_n in F$.

Z konstrukcji gramatyki wynika, że istnieje wtedy
wyprowadzenie

$ q_0 &=> a_1 q_1 \
      &=> a_1 a_2 q_2 \
      &=> dots \
      &=> a_1 a_2 dots a_(n-1) q_(n-1) \
      &=> a_1 a_2 dots a_n. $

Zależność zachodzi również w drugą stronę, ponieważ każde
zakończone wyprowadzenie musi wykorzystać produkcję
postaci $A -> a$, odpowiadającą przejściu do stanu
akceptującego automatu.

Zatem

$ L(G) = L(M) = L. $

Wszystkie produkcje skonstruowanej gramatyki mają
wymaganą postać

$ A -> a B quad "lub" quad A -> a. $

$square$
