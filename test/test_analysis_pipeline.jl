using Test, AsteroG, DataFrames, Statistics, CategoricalArrays
using AlgebraOfGraphics
import CairoMakie as PipelineMakie
const PipelineHT = AsteroG.HypothesisTests
const PipelineHTE = AsteroG.HypothesisTestsExtra

struct PipelineCustomResult <: AbstractStatResult
    probability::Float64
end
function AsteroG.statistical_table(result::PipelineCustomResult; component=:all)
    component == :all || throw(ArgumentError("Unsupported component."))
    return DataFrame(pvalue=[result.probability])
end

PipelineMakie.Makie.@recipe PipelineDots (values,) begin
    statistical_attributes(kind=:onesample)...
    sample_body_attributes(PipelineMakie.Makie.Scatter)...
end
PipelineMakie.Makie.convert_arguments(::Type{<:PipelineDots}, values::AbstractVector) = (values,)
PipelineMakie.Makie.types_for_plot_arguments(::Type{<:PipelineDots}, ::PipelineMakie.Makie.ConversionTrait) = Tuple{AbstractVector}
function PipelineMakie.Makie.plot!(plot::PipelineDots)
    prepare_statistics!(plot; kind=:onesample)
    PipelineMakie.Makie.map!(values -> zeros(length(values)), plot, [:sample_values], :baseline)
    PipelineMakie.Makie.scatter!(plot, plot.sample_values, plot.baseline; sample_body_options(plot, PipelineMakie.Makie.Scatter)...)
    draw_statmarks!(plot; kind=:onesample)
    return plot
end
PipelineMakie.Makie.boundingbox(plot::PipelineDots, space::Symbol=:data) = PipelineMakie.Makie.boundingbox(first(plot.plots), space)

@testset "Unified analysis pipeline" begin
    groups = repeat([:control, :low, :high], inner=5)
    values = [1., 2, 4, 3, 5, 3, 7, 4, 5, 8, 7, 9, 11, 8, 13]
    samples = [values[1:5], values[6:10], values[11:15]]
    @testset "Automatic intent and backend equivalence" begin
        overall = compute_stats(groups, values)
        @test overall.plan.requested_test == :auto
        @test overall.plan.test == :welch_anova
        @test isempty(overall.comparisons)
        @test only(overall.overall).p_value ≈ PipelineHT.pvalue(PipelineHTE.WelchANOVATest(samples))
        for (name, constructor) in ((:welch_t, PipelineHT.UnequalVarianceTTest), (:student_t, PipelineHT.EqualVarianceTTest))
            for alternative in (:two_sided, :greater, :less)
                result = compute_stats(groups[1:10], values[1:10]; test=name, alternative, conflevel=0.9)
                expected = constructor(samples[1], samples[2])
                record = only(result.comparisons)
                tail = alternative == :two_sided ? :both : alternative == :greater ? :right : :left
                @test record.p_value ≈ PipelineHT.pvalue(expected; tail)
                @test record.confint == PipelineHT.confint(expected; level=0.9, tail)
                @test record.estimate ≈ mean(samples[1]) - mean(samples[2])
            end
        end
        table = DataFrame(group=groups, value=values)
        from_table = compute_stats(table; response=:value, compare=:group)
        @test isequal(from_table.overall, overall.overall)
        @test_throws ArgumentError compute_stats(groups, values; test=:tukey)
        @test_throws ArgumentError compute_stats(groups, values; test=:welch_t)
        @test_throws ArgumentError compute_stats(groups, values; test=:welch_anova, alternative=:greater)
        @test_throws ArgumentError compute_stats(groups, values; test_options=(unknown=true,))
    end

    @testset "Comparison families, direction and multiplicity" begin
        result = compute_stats(groups, values; test=:welch_t, comparisons=:reference, reference=:control)
        @test result.plan.pairs == [(2, 1), (3, 1)]
        @test result.plan.adjust == :holm
        raw = [PipelineHT.pvalue(PipelineHT.UnequalVarianceTTest(samples[index], samples[1])) for index in 2:3]
        @test getproperty.(result.comparisons, :raw_pvalue) ≈ raw
        @test AsteroG._adjust_family([0.04, 0.001, 0.03], :holm) ≈ [0.06, 0.003, 0.06]
        @test all(record -> record.p_value >= record.raw_pvalue, result.comparisons)
        reversed = compute_stats(groups, values; test=:welch_t, comparisons=[(:control, :low)], alternative=:less)
        forward = compute_stats(groups, values; test=:welch_t, comparisons=[(:low, :control)], alternative=:greater)
        @test only(reversed.comparisons).p_value ≈ only(forward.comparisons).p_value
        @test only(reversed.comparisons).estimate ≈ -only(forward.comparisons).estimate
        @test compute_stats(groups, values; comparisons=:adjacent, order=[:high,:control,:low]).plan.pairs == [(2,1),(3,2)]
        @test_throws ArgumentError compute_stats(groups, values; comparisons=[(:low,:control),(:control,:low)])
        @test_throws ArgumentError compute_stats(groups, values; comparisons=[(:low,:low)])
        @test_throws ArgumentError compute_stats(groups, values; comparisons=[(:absent,:low)])
        @test_throws ArgumentError compute_stats(groups, values; reference=:control)
    end

    @testset "Post-hoc results preserve their semantics" begin
        for method in (:tukey, :tamhane, :dunn_bonferroni, :dunn_sidak, :nemenyi)
            result = compute_stats(groups, values; posthoc=method)
            @test length(result.overall) == 1
            @test length(result.comparisons) == 3
            @test length(result.cld_letters) == 3
            @test all(ismissing, getproperty.(result.comparisons, :raw_pvalue))
            @test getproperty.(result.comparisons, :p_value) == getproperty.(last(result.backends).comparisons, :p_value)
            @test getproperty.(result.comparisons, :rejected) == getproperty.(last(result.backends).comparisons, :rejected)
            @test nrow(statistical_results(result; format=:table)) == 4
            @test nrow(statistical_results(result; format=:table, component=:overall)) == 1
        end
        subset = compute_stats(groups, values; posthoc=:tamhane, comparisons=[(:high,:control)])
        @test isempty(subset.cld_letters)
        @test only(subset.comparisons).estimate > 0
        @test_throws ArgumentError layout_statmarks(subset, sample_anchors(sample_context(groups, values; result=subset)); marks=:cld)
        @test_throws ArgumentError compute_stats(groups, values; test=:welch_anova, posthoc=:tukey)
        @test_throws ArgumentError compute_stats(groups, values; posthoc=:tamhane, adjust=:holm)
        threshold = first(compute_stats(groups, values; posthoc=:tukey).comparisons).p_value
        boundary = compute_stats(groups, values; posthoc=:tukey, siglevel=threshold)
        @test !first(boundary.comparisons).rejected
        @test first(boundary.comparisons).rejected == first(last(boundary.backends).comparisons).rejected
    end

    @testset "Pairing is identity-based and auditable" begin
        paired_groups = [:a,:a,:a,:a,:b,:b,:b,:b]
        ids = [1,2,3,4,3,1,4,2]
        observations = [1.,3,4,8,5,3,11,7]
        result = compute_stats(paired_groups, observations; test=:paired_t, paired=true, id=ids)
        expected = PipelineHT.OneSampleTTest(observations[1:4], observations[[6,8,5,7]])
        @test only(result.comparisons).p_value ≈ PipelineHT.pvalue(expected)
        @test only(result.metadata.pair_samples).rows == ([1,2,3,4], [6,8,5,7])
        missing_values = Union{Missing,Float64}[observations...]
        missing_values[8] = missing
        incomplete = compute_stats(paired_groups, missing_values; paired=true, id=ids)
        @test incomplete.metadata.dropped_rows == [8]
        @test only(incomplete.metadata.pair_samples).rows == ([1,3,4],[6,5,7])
        @test_throws ArgumentError compute_stats(paired_groups, observations; paired=true)
        @test_throws ArgumentError compute_stats(paired_groups, observations; id=ids)
        @test_throws ArgumentError compute_stats(paired_groups, observations; paired=true, id=[1,1,3,4,1,2,3,4])
        @test_throws ArgumentError compute_stats(paired_groups, observations; test=:paired_t, id=ids)
        frame = DataFrame(group=paired_groups, value=observations, subject=ids)
        @test compute_stats(frame; response=:value, compare=:group, id=:subject, paired=true).comparisons == result.comparisons
    end

    @testset "Single-sample and ordinal inputs" begin
        result = compute_stats(samples[1]; test=:one_sample_t, null=0)
        @test only(result.overall).p_value ≈ PipelineHT.pvalue(PipelineHT.OneSampleTTest(samples[1], 0))
        @test compute_stats(samples[1]).plan.test == :none
        @test_throws ArgumentError compute_stats(samples[1]; test=:one_sample_t)
        ordinal = categorical(repeat(["low","middle","high","middle","high"], 3); ordered=true)
        levels!(ordinal, ["low","middle","high"])
        @test compute_stats(groups, ordinal).plan.test == :kruskal_wallis
        @test compute_stats(groups[1:10], ordinal[1:10]).plan.test == :mann_whitney
        @test compute_stats(groups[1:10], ordinal[1:10]; paired=true, id=repeat(1:5,2)).plan.test == :paired_sign
        @test_throws ArgumentError compute_stats(groups, ordinal; test=:welch_anova)
        @test_throws ArgumentError compute_stats(groups, values; test=:jonckheere_terpstra)
        trend = compute_stats(groups, values; test=:jonckheere_terpstra, order=[:control,:low,:high], alternative=:greater)
        @test only(trend.overall).p_value ≈ PipelineHT.pvalue(PipelineHTE.JonckheereTerpstraTest(samples); tail=:right)
        @test_throws ArgumentError compute_stats(groups, [NaN; values[2:end]])
        @test_throws ArgumentError compute_stats(groups, [Inf; values[2:end]])
        @test_throws ArgumentError compute_stats(groups, values; siglevel=1)
        @test_throws ArgumentError compute_stats(groups, values; conflevel=0)
    end

    @testset "Adapter reuse and display-only updates" begin
        calls = Ref(0)
        adapter = TestAdapter(kind=:twosample,
            run=(samples, options) -> begin
                calls[] += 1
                PipelineHT.UnequalVarianceTTest(samples...)
            end,
            summarize=(backend, options) -> (; pvalue=PipelineHT.pvalue(backend)))
        register_test!(:pipeline_test, adapter; aliases=(:pipeline_alias,),
            display_name="Pipeline test", description="Test registration metadata.", statistic=:t)
        try
            @test_throws ArgumentError register_test!(:pipeline_test, adapter)
            @test test_info(:pipeline_alias).canonical == :pipeline_test
            @test test_info(:pipeline_alias).name == "Pipeline test"
            @test :pipeline_alias in Iterators.flatten(list_tests().aliases)
            @test :pipeline_test in list_tests(kind=:twosample, data=:numeric).canonical
            @test_throws ArgumentError register_test!(:other_pipeline, adapter; aliases=(:pipeline_alias,))
            result = compute_stats(groups[1:10], values[1:10]; test=:pipeline_test)
            @test calls[] == 1
            for constructor in (sboxplot, sviolin, sbarswarm)
                _, _, plot = constructor(groups[1:10], values[1:10]; result)
                plot.color = plot.color[] isa Symbol ? :red : PipelineMakie.Makie.to_color(:red)
                plot.show_ns = false
                @test statistical_results(plot; format=:raw) === result
            end
            @test calls[] == 1
        finally
            unregister_test!(:pipeline_test)
        end
        @test !(:pipeline_test in list_tests().canonical)
        @test !(:pipeline_alias in Iterators.flatten(list_tests().aliases))
    end

    @testset "Lazy AoG sigmark and result display" begin
        table = DataFrame(group=groups[1:10], value=values[1:10])
        spec = data(table) * mapping(:group, :value) * sigmark(test=:wttest)
        analyzed = analysis(spec)
        @test analyzed.plan.test == :welch_t
        @test analyzed.plan.requested_test == :welch_t
        shown = sprint(show, MIME"text/plain"(), analyzed)
        @test occursin("AnalysisResult", shown)
        @test occursin("Comparisons", shown)
        @test occursin("welch_t", shown)
        @test occursin("control vs low", lowercase(shown))

        @test_logs (:warn, r"visual keywords override sigmark") begin
            figure = draw(spec * visual(SBoxPlot; test=:mann_whitney))
            plot = only(filter(item -> item isa SBoxPlot, only(figure.grid).axis.scene.plots))
            @test statistical_results(plot; format=:raw).plan.test == :mann_whitney
        end

        explicit = compute_stats(groups[1:10], values[1:10]; test=:student_t)
        figure = draw(spec * visual(SBoxPlot; result=explicit, test=:mann_whitney))
        plot = only(filter(item -> item isa SBoxPlot, only(figure.grid).axis.scene.plots))
        @test statistical_results(plot; format=:raw) === explicit
    end

    @testset "Plot contracts and shared cell pipeline" begin
        _, _, plot = sboxplot(groups, values)
        @test isempty(plot.mark_segments[])
        @test length(plot.mark_labels[]) == 1
        @test_throws Exception sboxplot(groups, values; marks=:bracket)
        _, _, paired_plot = sboxplot(groups[1:10], values[1:10]; paired=true, id=repeat(1:5,2))
        @test statistical_results(paired_plot; format=:raw).plan.test == :paired_t
        counts = [30 10;12 33]
        result = compute_stats(counts; test=:asr, adjust=:bh)
        @test result.backend.adj_pvals_matrix == compute_cell_stats(counts; test=:asr_bh).backend.adj_pvals_matrix
        _, _, cell = sbubble(counts; result)
        cell.colormap = :viridis
        @test statistical_results(cell; format=:raw) === result
        for constructor in (sdensity, shistogram)
            figure, _, single = constructor(values; test=:one_sample_t, null=0)
            original = statistical_results(single; format=:raw)
            @test PipelineMakie.Makie.boundingbox(single) == PipelineMakie.Makie.boundingbox(first(single.plots))
            single.color = single.color[] isa Symbol ? :orange : PipelineMakie.Makie.to_color(:orange)
            single.summaries = (:median,)
            @test statistical_results(single; format=:raw) === original
            @test length(single.summary_positions[]) == 1
            mktempdir() do directory
                destination = joinpath(directory, "univariate.svg")
                PipelineMakie.save(destination, figure)
                @test filesize(destination) > 1000
            end
        end
    end

    @testset "Alignment, mapping and reactive semantics" begin
        @test only(statistical_results(PipelineCustomResult(0.25); format=:table).pvalue) == 0.25
        _, _, custom_single = pipelinedots(values; null=0)
        @test statistical_results(custom_single; format=:raw).overall == compute_stats(values; null=0).overall
        numeric_groups = repeat([1,2], inner=5)
        identifiers = repeat(1:5, 2)
        frame = DataFrame(group=numeric_groups, value=values[1:10], subject=identifiers)
        figure = draw(data(frame) * mapping(:group => nonnumeric, :value, id=:subject => nonnumeric) *
            visual(SBoxPlot; test=:paired_t, paired=true))
        plotted = only(filter(plot -> plot isa SBoxPlot, only(figure.grid).axis.scene.plots))
        @test statistical_results(plotted; format=:raw).plan.paired
        @test only(statistical_results(plotted; format=:raw).metadata.pair_samples).counts == [5,5]
        frame.panel = repeat([:left,:right], inner=5)
        density = draw(data(frame) * mapping(:value, color=:panel) * visual(SDensity; null=0))
        @test length(filter(plot -> plot isa SDensity, only(density.grid).axis.scene.plots)) == 2
        missing_values = Union{Missing,Float64}[values[1:10]...]
        missing_values[2] = missing
        _, _, paired_plot = sboxplot(numeric_groups, missing_values; paired=true, id=identifiers)
        recorded = only(statistical_results(paired_plot; format=:raw).metadata.pair_samples)
        @test recorded.rows == ([1,3,4,5],[6,8,9,10])
        @test_throws ArgumentError compute_stats(numeric_groups, missing_values; paired=true, id=[1,1,3,4,5,1,2,3,4,5])
        _, _, transparent = sboxplot(groups, values; alpha=0.3, siglevel=0.01)
        @test transparent.stat_context[].stats.plan.siglevel == 0.01
        body = only(filter(child -> child isa PipelineMakie.Makie.BoxPlot, transparent.plots))
        @test body.alpha[] ≈ 0.3
        _, _, hidden = sboxplot([:only,:only,:only], [1.,2,3]; test=:none)
        @test isempty(hidden.mark_labels[])
        _, _, single_missing = shistogram(Union{Missing,Float64}[1,missing,3,4]; null=0, summaries=())
        @test statistical_results(single_missing; format=:raw).metadata.retained_rows == [1,3,4]
        @test isempty(single_missing.summary_positions[])
        for constructor in (sdensity, shistogram)
            _, _, plot = constructor(values; null=0)
            result = statistical_results(plot; format=:raw)
            plot.direction = plot.direction[] == :x ? :y : :x
            @test length(plot.summary_y[]) == 2
            @test isempty(plot.summary_x[])
            @test statistical_results(plot; format=:raw) === result
            if plot isa SDensity
                plot.bandwidth = 0.8
            else
                plot.bins = 6
            end
            @test statistical_results(plot; format=:raw) === result
            PipelineMakie.Makie.update!(plot; arg1=values .+ 1)
            @test statistical_results(plot; format=:raw) !== result
        end
        @test_throws ArgumentError compute_stats(groups, values; posthoc=:tamhane, siglevel=0.01, conflevel=0.95)
        @test compute_stats(groups, values; posthoc=:tamhane, siglevel=0.01).plan.conflevel == 0.99
        category_groups = categorical(string.(groups); ordered=true)
        levels!(category_groups, ["high","control","low"])
        _, _, ordered_plot = sboxplot(category_groups, values)
        @test ordered_plot.stat_context[].stats.groups == ["high","control","low"]
        @test ordered_plot.stat_context[].labels == ["high","control","low"]
        @test statistical_spec(SBoxPlot).supports == (:bracket,:cld,:overall)
        @test statistical_spec(SDensity).supports == (:overall,)
        @test_throws ArgumentError statistical_results(compute_stats([30 10;12 33]); format=:table, component=:overall)
    end
end
