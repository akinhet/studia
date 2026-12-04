# Piotr Zieniewicz 283961
# Zadanie 5 - interpolacja w węzłach równoodległych.
ENV["GKSwstype"] = "100"  # rysowanie do plików bez otwierania okien
include(joinpath(@__DIR__, "Interpolacja.jl"))
using .Interpolacja
using Plots

out = joinpath(@__DIR__, "wykresy")
mkpath(out)

for n in (5, 10, 15)
    # (a) exp(x), przedział [0,1]
    p = rysujNnfx(x -> exp(x), 0.0, 1.0, n; wezly=:rownoodlegle)
    savefig(p, joinpath(out, "z5a_n$(n).svg"))

    # (b) x^2*sin(x), przedział [-1,1]
    p = rysujNnfx(x -> x^2 * sin(x), -1.0, 1.0, n; wezly=:rownoodlegle)
    savefig(p, joinpath(out, "z5b_n$(n).svg"))
end
