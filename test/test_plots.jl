using Test
using Random
using DataFrames
using AlgebraOfGraphics
using CairoMakie
using Makie
using RDatasets
using PalmerPenguins

using AsteroG

# ------------------------------------------------------------
# Helpers
# ------------------------------------------------------------
function savefig_safe(fig, path::AbstractString)
    mkpath(dirname(path))
    save(path, fig)
    return isfile(path)
end

Random.seed!(42)

# ------------------------------------------------------------
# Load data
# ------------------------------------------------------------
iris = dataset("datasets", "iris")  # columns: SepalLength, SepalWidth, PetalLength, PetalWidth, Species
penguins = dropmissing(PalmerPenguins.load() |> DataFrame)  # columns: species, island, bill_length_mm, flipper_length_mm, sex, ...

rename!(iris, Symbol.(names(iris)))
rename!(penguins, Symbol.(names(penguins)))

# ------------------------------------------------------------
# 1) Two-sample (numeric dv + 2 groups) -> scope=:pairwise + Bracket
# ------------------------------------------------------------
@testset "Two-sample Welch t-test + Bracket" begin
    df = filter(:Species => x -> x in ["setosa", "versicolor"], iris)

    base_posi = data(df) * mapping(:Species, :SepalLength, color=:Species) * visual(BoxPlot)
    base_name = data(df) * mapping(x=:Species, y=:SepalLength, color=:Species) * visual(BoxPlot)

    spec = sigmark(
        method = :wttest,
        scope = :pairwise,
        display_type = AsteroG.Bracket,
        compare = :x,
        alpha = 0.05,
        show_ns = true,
        label_size = 20,
        color="red"
    )

    plt_posi = base_posi * spec
    plt_name = base_name * spec

    fig = draw(plt)

    @test fig isa Figure
    @test savefig_safe(fig, "test/output/twosample_wttest_bracket.png")
end

# ------------------------------------------------------------
# 2) Multi-sample overall -> AnnotationOnly
# ------------------------------------------------------------
@testset "Multi-sample overall ANOVA + AnnotationOnly" begin
    df = iris

    base = data(df) * mapping(:Species, :SepalLength) * visual(BoxPlot)

    spec = sigmark(
        method = :anova,
        scope = :overall,
        display_type = AnnotationOnly,
        compare = :x,
        alpha = 0.05
    )

    plt = base * spec
    fig = draw(plt)

    @test fig isa Figure
    @test savefig_safe(fig, "test/output/multisample_overall_anova_annotation.png")
end

# ------------------------------------------------------------
# 3) Multi-sample pairwise -> Bracket (posthoc)
# ------------------------------------------------------------
@testset "Multi-sample pairwise ANOVA + Tukey + Bracket" begin
    df = iris

    base = data(df) * mapping(:Species, :SepalLength) * visual(Violin)

    spec = sigmark(
        method = :anova,
        scope = :pairwise,
        posthoc = :tukey,
        display_type = Bracket,
        compare = :x,
        alpha = 0.05,
        correction = :none
    )

    plt = base * spec
    fig = draw(plt)

    @test fig isa Figure
    @test savefig_safe(fig, "test/output/multisample_pairwise_tukey_bracket.png")
end

# ------------------------------------------------------------
# 4) Multi-sample pairwise -> CLD
# ------------------------------------------------------------
@testset "Multi-sample pairwise Kruskal + CLD" begin
    df = iris

    base = data(df) * mapping(:Species, :PetalLength) * visual(BoxPlot)

    spec = sigmark(
        method = :kruskal,
        scope = :pairwise,
        posthoc = :dunn_bonferroni,
        display_type = CLD,
        compare = :x,
        alpha = 0.05,
        show_ns = false
    )

    plt = base * spec
    fig = draw(plt)

    @test fig isa Figure
    @test savefig_safe(fig, "test/output/multisample_pairwise_kruskal_cld.png")
end

# ------------------------------------------------------------
# 5) One-sample -> AnnotationOnly
# ------------------------------------------------------------
@testset "One-sample t-test + AnnotationOnly" begin
    # one-sample: mu=5.8
    df = select(iris, :SepalLength)
    df.group = fill("all", nrow(df))

    base = data(df) * mapping(:group, :SepalLength) * visual(BoxPlot)

    spec = sigmark(
        mu = 5.8,
        method = :ttest1,
        scope = :overall,
        display_type = AnnotationOnly,
        compare = :x,
        alpha = 0.05
    )

    plt = base * spec
    fig = draw(plt)

    @test fig isa Figure
    @test savefig_safe(fig, "test/output/onesample_ttest_annotation.png")
end

# ------------------------------------------------------------
# 6) Contingency overall -> AnnotationOnly
# ------------------------------------------------------------
@testset "Contingency overall Chi-square + AnnotationOnly" begin
    # penguins: species vs sex，都是分类变量
    df = select(penguins, :species, :sex)

    # 这里 y 也放分类变量，符合你 contingency 的 dispatch 逻辑
    # compare=:x => iv=:x, dv=:y，会走 contingency
    base = data(df) * mapping(:species, :sex) * visual(Heatmap)

    spec = sigmark(
        method = :chisq,
        scope = :overall,
        display_type = AnnotationOnly,
        compare = :x,
        alpha = 0.05
    )

    plt = base * spec
    fig = draw(plt)

    @test fig isa Figure
    @test savefig_safe(fig, "test/output/contingency_overall_chisq_annotation.png")
end

# ------------------------------------------------------------
# 7) Contingency row-wise pairwise -> AnnotationOnly
# ------------------------------------------------------------
@testset "Contingency row posthoc + AnnotationOnly" begin
    df = select(penguins, :species, :sex)

    base = data(df) * mapping(:species, :sex) * visual(Heatmap)

    spec = sigmark(
        method = :chisq,
        scope = :pairwise,       # contingency row-wise posthoc
        display_type = AnnotationOnly,
        compare = :x,
        alpha = 0.05,
        correction = :bonferroni
    )

    plt = base * spec
    fig = draw(plt)

    @test fig isa Figure
    @test savefig_safe(fig, "test/output/contingency_row_posthoc_annotation.png")
end

# ------------------------------------------------------------
# 8) Contingency cell-wise -> Cell
# ------------------------------------------------------------
@testset "Contingency cell posthoc + Cell" begin
    df = select(penguins, :species, :sex)

    # 为了让 Cell 文本贴到每个 x 组上，图仍用 species 做 x
    # y 用一个数值占位（每行都为 1.0），只为满足几何定位需要
    df_plot = DataFrame(
        species = df.species,
        y = ones(Float64, nrow(df)),
        sex = df.sex
    )

    base = data(df_plot) * mapping(:species, :y, color = :sex) * visual(BarPlot)

    spec = sigmark(
        method = :chisq,
        scope = :cell,
        display_type = Cell,
        compare = :x,
        alpha = 0.05,
        correction = :bonferroni
    )

    plt = base * spec
    fig = draw(plt)

    @test fig isa Figure
    @test savefig_safe(fig, "test/output/contingency_cell_posthoc_cell.png")
end
