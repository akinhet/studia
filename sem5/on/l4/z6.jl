# Piotr Zieniewicz 283961
# Zadanie 6 - porównanie węzłów równoodległych i Czebyszewa.
ENV["GKSwstype"] = "100"
include(joinpath(@__DIR__, "Interpolacja.jl"))
using .Interpolacja
using Plots

out = joinpath(@__DIR__, "wykresy")
mkpath(out)

# (nazwa pliku, funkcja, początek i koniec przedziału)
przypadki = (
    ("z6a", x -> abs(x), -1.0, 1.0),
    ("z6b", x -> 1 / (1 + x^2), -5.0, 5.0)
)

for (nazwa, f, a, b) in przypadki
    for n in (5, 10, 15)
        p1 = rysujNnfx(f, a, b, n; wezly=:rownoodlegle)
        p2 = rysujNnfx(f, a, b, n; wezly=:czebyszew)

        # Obie metody obok siebie, ze wspólną skalą osi Y.
        p = plot(p1, p2; layout=(1, 2), size=(1100, 420), link=:y)
        savefig(p, joinpath(out, "$(nazwa)_n$(n).svg"))
    end
end
