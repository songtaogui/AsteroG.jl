# test/runtests.jl

using Test
using AsteroG
using DataFrames
using Statistics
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
    
    @testset "Types - SigMarkSpec Construction" begin
        # 测试默认构造
        spec = SigMarkSpec(compare=:x)
        @test spec.compare == :x
        @test spec.alpha == 0.05
        @test spec.method == :auto
        @test spec.display_type == Bracket
        
        # 测试自定义参数
        spec2 = SigMarkSpec(
            compare=:color,
            method=:t_test,
            alpha=0.01,
            display_type=CLD
        )
        @test spec2.compare == :color
        @test spec2.alpha == 0.01
        @test spec2.display_type == CLD
    end
    
    @testset "Inference - Basic Statistical Tests" begin
        # 创建测试数据
        df = DataFrame(
            group = repeat(["A", "B", "C"], inner=10),
            value = vcat(
                randn(10) .+ 0,    # Group A: mean ≈ 0
                randn(10) .+ 2,    # Group B: mean ≈ 2
                randn(10) .+ 4     # Group C: mean ≈ 4
            )
        )
        
        spec = SigMarkSpec(compare=:x, method=:anova, scope=:overall)
        mapping_dict = Dict(:x => :group, :y => :value)
        
        result = get_stats(df, spec, mapping_dict)
        
        @test result isa StatResult
        @test result.test_name != ""
        @test result.pvalue isa Float64
        @test 0 <= result.pvalue <= 1
        @test haskey(result.annotations, :stars)
    end
    
    @testset "Inference - Pairwise Comparisons" begin
        df = DataFrame(
            group = repeat(["A", "B"], inner=15),
            value = vcat(randn(15), randn(15) .+ 1)
        )
        
        spec = SigMarkSpec(compare=:x, method=:ttest, scope=:pairwise)
        mapping_dict = Dict(:x => :group, :y => :value)
        
        result = get_stats(df, spec, mapping_dict)
        
        @test !isnothing(result.comparison_pairs)
        @test length(result.comparison_pairs) == 1  # A vs B
        @test result.comparison_pairs[1] == ("A", "B") || 
              result.comparison_pairs[1] == ("B", "A")
    end
    
    @testset "Inference - One-Sample Test" begin
        df = DataFrame(
            group = repeat(["A"], 20),
            value = randn(20) .+ 5
        )
        
        spec = SigMarkSpec(compare=:x, mu=0.0)
        mapping_dict = Dict(:x => :group, :y => :value)
        
        result = get_stats(df, spec, mapping_dict)
        
        @test result.test_name == "One-Sample T-Test"
        @test haskey(result.extra, :mu)
        @test result.extra[:mu] == 0.0
    end
    
    @testset "Geometry - Bracket Layout" begin
        # 创建模拟的 StatResult
        stat_result = StatResult(
            test_name="T-Test (Pairwise)",
            pvalue=[0.01, 0.03, 0.001],
            annotations=Dict(:stars => ["**", "*", "***"]),
            comparison_pairs=[("A", "B"), ("B", "C"), ("A", "C")]
        )
        
        df = DataFrame(
            group = repeat(["A", "B", "C"], inner=5),
            value = repeat([1.0, 2.0, 3.0], inner=5)
        )
        
        mapping_dict = Dict(:x => :group, :y => :value)
        spec = SigMarkSpec(compare=:x, display_type=Bracket)
        
        geo = AsteroG.layout_brackets(stat_result, df, mapping_dict, spec)
        @test geo isa GeometryData
        @test length(geo.x) == 3
        @test length(geo.labels) == 3
        @test geo.geom_type == :bracket
        @test all(isfinite, geo.y)
        @test all(geo.y .> 2)
    end
    
    @testset "Geometry - CLD Layout" begin
        stat_result = StatResult(
            test_name="ANOVA + Tukey",
            pvalue=[0.01, 0.03, 0.001],
            annotations=Dict(:cld => Dict("A" => "a", "B" => "b", "C" => "b"))
        )
        
        df = DataFrame(
            group = repeat(["A", "B", "C"], inner=5),
            value = repeat([1.0, 2.0, 3.0], inner=5)
        )
        
        mapping_dict = Dict(:x => :group, :y => :value)
        spec = SigMarkSpec(compare=:x, display_type=CLD)
        
        geo = AsteroG.layout_cld(stat_result, df, mapping_dict, spec)
        @test geo.geom_type == :text
        @test "a" in geo.labels
        @test "b" in geo.labels
        @test geo.labels == ["a", "b", "b"]
        @test all(geo.y .> [1, 2, 3])
    end
    
    @testset "Presets" begin
        nature_spec = Presets.nature()
        @test nature_spec.display_type == Bracket
        @test nature_spec.alpha == 0.05
        @test nature_spec.show_ns == true
        
        clinical_spec = Presets.clinical()
        @test clinical_spec.display_type == AnnotationOnly
        @test clinical_spec.offset == 0.1
        
        bio_spec = Presets.biostatistics()
        @test bio_spec.display_type == CLD
        @test bio_spec.scope == :pairwise
    end
    
    @testset "Edge Cases" begin
        # 空数据
        df_empty = DataFrame(group=String[], value=Float64[])
        spec = SigMarkSpec(compare=:x)
        mapping_dict = Dict(:x => :group, :y => :value)
        
        @test_throws ErrorException get_stats(df_empty, spec, mapping_dict)
        
        # 单组数据
        df_single = DataFrame(group=["A", "A", "A"], value=[1.0, 2.0, 3.0])
        # 应该抛出错误或返回特殊结果
        
        # 缺失值
        df_missing = DataFrame(
            group = ["A", "B", "A", "B"],
            value = [1.0, missing, 3.0, 4.0]
        )
        # 应该能够处理或给出明确错误
    end
    
end
