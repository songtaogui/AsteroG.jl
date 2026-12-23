@testset "Exported API documentation" begin
    for name in names(AsteroG)
        @test Base.Docs.hasdoc(AsteroG, name)
        text = string(Base.Docs.doc(Base.Docs.Binding(AsteroG, name)))
        @test !occursin(r"\p{Han}", text)
        if getfield(AsteroG, name) isa Function
            @test length(text) >= 250
            @test !occursin("No documentation found", text)
        end
    end
    for name in (:nature, :clinical, :biostatistics)
        @test Base.Docs.hasdoc(AsteroG.Presets, name)
    end
end
