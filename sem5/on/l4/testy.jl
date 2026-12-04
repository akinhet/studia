# Piotr Zieniewicz 283961
# Proste testy poprawności funkcji z zadań 1-3.
include(joinpath(@__DIR__, "Interpolacja.jl"))
using .Interpolacja
using Test

@testset "Interpolacja Newtona" begin
    # f(t) = t^2 + 2t + 3
    x = [0.0, 1.0, 2.0]
    f = [3.0, 6.0, 11.0]
    fx = ilorazyRoznicowe(x, f)

    @test fx ≈ [3.0, 3.0, 1.0]
    @test f == [3.0, 6.0, 11.0]  # funkcja nie zmienia argumentu
    @test warNewton(x, fx, 1.5) ≈ 8.25
    @test naturalna(x, fx) ≈ [3.0, 2.0, 1.0]
    @test fx ≈ [3.0, 3.0, 1.0]  # naturalna nie zmienia argumentu

    # Wielomian stopnia 0.
    @test ilorazyRoznicowe([2.0], [4.0]) == [4.0]
    @test warNewton([2.0], [4.0], 9.0) == 4.0
    @test naturalna([2.0], [4.0]) == [4.0]
end
