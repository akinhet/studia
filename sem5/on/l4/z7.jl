# Piotr Zieniewicz 283961
# Zadanie 7 - wpływ zaburzenia w pojedynczym węźle.
ENV["GKSwstype"] = "100"
include(joinpath(@__DIR__, "Interpolacja.jl"))
using .Interpolacja
using Plots

out = joinpath(@__DIR__, "wykresy")
mkpath(out)

a, b = 0.0, 2.0 * pi
n = 10  # stopień 10, czyli 11 węzłów x0,...,x10
f = x -> sin(x)

x = collect(range(a, b; length=n + 1))  # węzły równoodległe
y = f.(x)                               # dokładne wartości w węzłach

yz = copy(y)    # wartości obarczone błędem pomiaru
k = 6           # x5, środkowy węzeł (Julia indeksuje od 1)
yz[k] += 0.5

fx = ilorazyRoznicowe(x, y)
fz = ilorazyRoznicowe(x, yz)

t = collect(range(a, b; length=2001))
nt = [warNewton(x, fx, ti) for ti in t]  # interpolacja bez zaburzenia
nz = [warNewton(x, fz, ti) for ti in t]  # interpolacja po zaburzeniu

# Wykres funkcji dokładnej i interpolacji bez zaburzenia z zadania 4.
p = rysujNnfx(f, a, b, n; wezly=:rownoodlegle)
plot!(p, t, nz; label="N_10(x) po zaburzeniu", linewidth=2, color=:red)
scatter!(p, [x[k]], [yz[k]]; label="Zaburzony węzeł", color=:red, markersize=5)
plot!(p; title="Wpływ zaburzenia f(x5) o 0.5", size=(850, 500))
savefig(p, joinpath(out, "z7.svg"))

# Maksymalne odchylenia na siatce punktów użytej do rysowania.
println("max |f - N| = ", maximum(abs.(f.(t) .- nt)))
println("max |f - Nz| = ", maximum(abs.(f.(t) .- nz)))
println("max |N - Nz| = ", maximum(abs.(nt .- nz)))
