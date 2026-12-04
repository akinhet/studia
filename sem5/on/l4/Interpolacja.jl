# Piotr Zieniewicz 283961
module Interpolacja

using Plots

export ilorazyRoznicowe, warNewton, naturalna, rysujNnfx

# Zadanie 1
# x - węzły interpolacji, f - wartości funkcji w węzłach.
# Wynik: wektor ilorazów różnicowych f[x0, ..., xk].
function ilorazyRoznicowe(x::Vector{Float64}, f::Vector{Float64})
    n = length(x) - 1  # stopień wielomianu
    fx = copy(f)       # ilorazy różnicowe, początkowo rzędu 0

    for k in 1:n
        for i in (n + 1):-1:(k + 1)
            fx[i] = (fx[i] - fx[i - 1]) / (x[i] - x[i - k])
        end
    end

    return fx
end

# Zadanie 2
# x - węzły, fx - ilorazy różnicowe, t - punkt obliczenia.
# Wynik: wartość wielomianu Newtona w punkcie t.
function warNewton(x::Vector{Float64}, fx::Vector{Float64}, t::Float64)
    n = length(x) - 1
    nt = fx[n + 1]  # współczynnik najwyższego stopnia

    for i in n:-1:1
        nt = fx[i] + (t - x[i]) * nt
    end

    return nt
end

# Zadanie 3
# x - węzły, fx - współczynniki postaci Newtona.
# Wynik: a = [a0, a1, ..., an], współczynniki postaci naturalnej.
function naturalna(x::Vector{Float64}, fx::Vector{Float64})
    n = length(x) - 1
    a = copy(fx)  # współczynniki aktualizowane w miejscu

    # Rozwijanie kolejnych nawiasów postaci zagnieżdżonej Newtona.
    for i in n:-1:1
        for j in i:n
            a[j] = a[j] - x[i] * a[j + 1]
        end
    end

    return a
end

# Funkcja pomocnicza: n+1 węzłów na przedziale [a,b].
# wezly - rodzaj węzłów (:rownoodlegle lub :czebyszew).
function wezlyInterpolacji(a::Float64, b::Float64, n::Int, wezly::Symbol)
    n >= 0 || throw(ArgumentError("n musi być nieujemne"))
    a < b || throw(ArgumentError("Wymagane a < b"))

    if wezly == :rownoodlegle
        # Dla stopnia zero przyjmujemy pojedynczy węzeł w środku.
        return n == 0 ? [(a + b) / 2] : collect(range(a, b; length=n + 1))
    elseif wezly == :czebyszew
        # Zera T_(n+1), przeskalowane z [-1,1] do [a,b].
        # Odwrócona kolejność k daje węzły rosnące.
        return [(a + b) / 2 + (b - a) / 2 * cospi((2k + 1) / (2(n + 1)))
                for k in n:-1:0]
    else
        throw(ArgumentError("Nieznany rodzaj węzłów: $wezly"))
    end
end

# Zadanie 4
# f - interpolowana funkcja, a,b - końce przedziału, n - stopień.
# wezly - rodzaj węzłów interpolacji.
# Wynik: obiekt Plot, który można wyświetlić lub zapisać przez savefig.
function rysujNnfx(f, a::Float64, b::Float64, n::Int; wezly::Symbol=:rownoodlegle)
    x = wezlyInterpolacji(a, b, n, wezly)  # n+1 węzłów
    y = Float64.(f.(x))                  # wartości funkcji w węzłach
    fx = ilorazyRoznicowe(x, y)

    t = collect(range(a, b; length=2001))   # punkty do rysowania
    ft = f.(t)                              # wartości dokładne
    nt = [warNewton(x, fx, ti) for ti in t]  # wartości interpolowane

    rodzaj = wezly == :rownoodlegle ? "równoodległe" : "Czebyszewa"
    p = plot(t, ft;
        label="f(x)", linewidth=2, color=:black,
        xlabel="x", ylabel="y", title="n = $n, węzły $rodzaj",
        legend=:best, size=(750, 450))
    plot!(p, t, nt; label="N_$n(x)", linewidth=2, linestyle=:dash, color=:blue)
    scatter!(p, x, y; label="Węzły", markersize=3, color=:black)

    return p
end

end # module Interpolacja
