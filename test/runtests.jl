# test/runtests.jl

using Test
using AsteroG
using DataFrames
using Statistics
include("test_catalogue_defaults.jl")
include("test_documentation.jl")
include("test_theme.jl")
include("test_toolkit_integration.jl")
include("test_sboxplot.jl")
include("test_recipe_protocol.jl")
include("test_cells_and_groups.jl")
include("test_bubble_rankshift.jl")
include("test_missing_and_keywords.jl")

@testset "AsteroG.jl" begin
    
    @testset "Utils - p_to_stars" begin
        @test p_to_stars(0.0001, true) == "***"
        @test p_to_stars(0.005, true) == "**"
        @test p_to_stars(0.03, true) == "*"
        @test p_to_stars(0.1, true) == "ns"
        @test p_to_stars(0.1, false) == ""
        @test p_to_stars(NaN, true) == "NA"
        @test p_to_stars(NaN, false) == "NA"
        @test p_to_stars(Inf, false) == "NA"
        @test p_to_stars(Float32(0.02)) == "*"
        
        # 边界测试
        @test p_to_stars(0.001, true) == "***"  # 应该是 *** 还是 **?
        @test p_to_stars(0.05, true) == "*"     # 边界值
    end
    
    @testset "Utils - format_pvalue" begin
        @test format_pvalue(0.0421) == "0.042"
        @test format_pvalue(0.0002) == "<0.001"
        @test format_pvalue(NaN) == "N/A"
        @test format_pvalue(Inf) == "N/A"
        @test format_pvalue(0.0006, threshold=0.0001) == "0.001"
    end
    
end

include("test_analysis_pipeline.jl")
include("test_sigmark.jl")
include("test_partitioned_analysis.jl")
include("test_regression.jl")
include("test_expression_upgrade.jl")
include("test_annotation_limits.jl")
