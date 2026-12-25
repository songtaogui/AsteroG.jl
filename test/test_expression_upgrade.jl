using Test, AsteroG, CairoMakie, DataFrames, Statistics, GLM, StatsModels, Distributions
import StatsAPI
using AlgebraOfGraphics

@testset "Expression upgrade" begin
@testset "Reports and retained sample semantics" begin
    result = compute_stats([:A,:A,:A,:B,:B,:B], [1.,2,4,3,5,7])
    @test occursin("A: n = 3", statistical_report(result))
    @test occursin("t(", statistical_report(result))
    @test occursin("95% CI", statistical_report(result; report=:detailed))
    @test statistical_report(result; report=:none, show_n=false) == ""
    @test_throws ArgumentError statistical_report(result; report=:wrong)
    paired = compute_stats([:A,:A,:A,:B,:B,:B,:B], [1.,2,4,3,5,7,9]; paired=true, id=[1,2,3,1,2,3,4])
    @test occursin("B: n_obs = 4", statistical_report(paired))
    @test occursin("n_pairs = 3", statistical_report(paired))
    pair_table = statistical_table(paired)
    @test only(pair_table.n_obs) == 7
    @test only(pair_table.n_pairs) == 3
    @test only(pair_table.n1) == only(pair_table.n2) == 3
    @test only(pair_table.conflevel) == 0.95
    figure, axis, plot = sdensity([1.,2,4,5]; null=0, report=:detailed)
    @test occursin("CI", plot.analysis_label[])
    @test plot.sample_count_label[] == "n = 4"
    previous = plot.stat_context[].stats
    plot.report = :none
    @test plot.analysis_label[] == ""
    @test plot.stat_context[].stats === previous
    figure, axis, plot = sproportion([40 20;15 45]; text_by=:proportion)
    @test any(contains("66.7%"), plot.proportion_labels[])
    @test plot.count_labels[] == ["N = 60", "N = 60"]
    previous = plot.cell_context[].stats
    plot.text_by = :count
    @test any(startswith("40"), plot.proportion_labels[])
    @test plot.cell_context[].stats === previous
    plot.text_threshold = 0.9
    @test !any(contains("40"), plot.proportion_labels[])
end

@testset "ECDF and QQ geometry" begin
    figure, axis, plot = secdf([1.,1,2,4]; test=:none)
    @test plot.ecdf_points[] == Point2f[(1,0),(1,0.5),(2,0.5),(2,0.75),(4,0.75),(4,1)]
    @test isempty(statistical_results(plot; format=:raw).overall)
    Makie.update!(plot; arg1=[2.,2,3,5,5])
    @test plot.ecdf_points[][end] == Point2f(5,1)
    @test plot.sample_count_label[] == "n = 5"
    figure, axis, plot = sqq([-2.,-1,0,1,2]; line=:identity)
    @test first.(plot.qq_points[]) ≈ quantile.(Normal(), ((1:5).-0.5)./5)
    @test last.(plot.qq_points[]) == [-2,-1,0,1,2]
    @test all(point -> point[1] == point[2], plot.qq_line[])
    figure, axis, plot = sqq([1.,2,3,4]; reference_sample=[1.,2,4,8,16], line=:none)
    @test first.(plot.qq_points[]) ≈ quantile([1.,2,4,8,16], ((1:4).-0.5)./4)
    @test isempty(plot.qq_line[])
    @test_throws ArgumentError AsteroG._qq_geometry([1.,2], Normal(), [1.,1], :quartiles, true)
    @test_throws r"finite numerical observations" secdf([1.,NaN])
    table = DataFrame(value=[1.,2,4,5, 2,3,5,7], group=repeat(["A","B"],inner=4))
    @test draw(data(table)*mapping(:value; color=:group)*visual(SECDF)) !== nothing
    @test draw(data(table)*mapping(:value; col=:group)*sigmark(test=:one_sample_t,null=0)*visual(SQQ)) !== nothing
end

@testset "Regression effects and diagnostics" begin
    table = DataFrame(x=collect(1.:12.), y=[1.,3,2,4,6,4,8,7,9,8,11,10])
    result = compute_regression(table, @formula(y~x))
    grid = DataFrame(x=[2.,4,6])
    native = StatsAPI.predict(result.backend, grid; interval=:prediction)
    prediction = predict_regression(result, grid; interval=:prediction)
    @test prediction.lower ≈ native.lower
    @test prediction.upper ≈ native.upper
    @test all(==(:prediction), prediction.interval)
    contrast = regression_contrast(result, DataFrame(x=[2.]), DataFrame(x=[1.]))
    @test only(contrast.estimate) ≈ result.coefficients.estimate[2]
    @test only(contrast.stderr) ≈ result.coefficients.stderr[2]
    diagnostics = regression_diagnostics(result)
    @test diagnostics.row == 1:12
    @test diagnostics.residual ≈ StatsAPI.residuals(result.backend)
    @test diagnostics.cooks_distance ≈ GLM.cooksdistance(result.backend.model)
    @test sum(diagnostics.leverage) ≈ 2
    @test nrow(regression_diagnostics(result; residual=:standardized)) == 12
    @test length(regdiagnostics(result).axes) == 4
    @test_throws ArgumentError regression_effects(result; scale=:ratio)
    binary = DataFrame(x=repeat([-2.,-1,0,1,2],inner=8), y=Float64[repeat([0,0,0,0,0,0,0,1],1); repeat([0,0,0,0,0,1,1,1],1); repeat([0,0,0,0,1,1,1,1],1); repeat([0,0,0,1,1,1,1,1],1); repeat([0,1,1,1,1,1,1,1],1)])
    model = compute_regression(binary, @formula(y~x); model=:glm, family=Binomial())
    effects = regression_effects(model; scale=:ratio)
    @test effects.effect ≈ exp.(model.coefficients.estimate)
    @test effects.effect_name == [:baseline_odds,:odds_ratio]
    predicted = predict_regression(model, grid)
    @test all(0 .< predicted.lower .< predicted.upper .< 1)
    differences = regression_contrast(model, DataFrame(x=[1.]), DataFrame(x=[0.]))
    @test only(differences.estimate) ≈ only(predict_regression(model,DataFrame(x=[1.])).prediction)-only(predict_regression(model,DataFrame(x=[0.])).prediction)
    @test only(differences.stderr) > 0
    first_design = [1.0 1.0]
    second_design = [1.0 0.0]
    first_probability = only(predict_regression(model,DataFrame(x=[1.])).prediction)
    second_probability = only(predict_regression(model,DataFrame(x=[0.])).prediction)
    gradient = first_probability*(1-first_probability)*first_design - second_probability*(1-second_probability)*second_design
    @test only(differences.stderr)^2 ≈ only(gradient*StatsAPI.vcov(model.backend)*transpose(gradient))
    @test_throws ArgumentError predict_regression(model,grid; interval=:prediction)
    @test length(regdiagnostics(model).axes) == 2
    @test all(isfinite, regression_diagnostics(model; residual=:pearson).residual)
    figure, axis, plot = scoefficient(model; effect_scale=:ratio)
    @test plot.effect_reference[] == 1
    @test plot.coefficient_estimates[] ≈ effects.effect
end

@testset "Ridges and real paired coordinates" begin
    groups = repeat([1,2,3],inner=4)
    values = [1.,2,3,4,2,3,4,6,4,5,7,8]
    figure, axis, plot = sridge(groups,values; test=:none)
    @test length(plot.ridge_polygons[]) == 3
    @test length(plot.ridge_quantiles[]) == 6
    previous = plot.stat_context[].stats
    plot.bandwidth = 0.8
    @test plot.stat_context[].stats === previous
    @test_throws ArgumentError AsteroG._ridge_geometry(plot.stat_context[],plot.sample_positions[],values,-1,32,:peak,0.8,(),:horizontal,:blue)
    for algorithm in (:none,:uniform,:default)
        figure, axis, plot = sbeeswarm(groups,values; paired=true, id=repeat(1:4,3), comparisons=:adjacent, order=[1,2,3], connect_pairs=true, algorithm)
        @test length(plot.pair_segments[]) == 16
        swarm = first(filter(child -> child isa AsteroG.SwarmMakie.Beeswarm, plot.plots))
        @test all(point -> point in swarm.beeswarm[], plot.pair_segments[])
        @test plot.pair_segments[][1:2] == Point2f[swarm.beeswarm[][5],swarm.beeswarm[][1]]
        @test maximum(last,plot.stat_limit_points[]) > maximum(last,plot.mark_anchors[])
        plot.connect_pairs = false
        @test isempty(plot.pair_segments[])
    end
    @test_throws r"connect_pairs requires explicit subject IDs" sbeeswarm(groups,values; connect_pairs=true)
    table = DataFrame(group=string.(groups), value=values)
    @test draw(data(table)*mapping(:group,:value; color=:group)*visual(SRidge,test=:none)) !== nothing
    incomplete_groups = ["A","A","A","B","B","B","B"]
    incomplete_values = [1.,2,4,3,5,7,8]
    _,_,incomplete_plot = sbeeswarm(incomplete_groups,incomplete_values;
        paired=true,id=[1,2,3,1,2,3,4],connect_pairs=true,algorithm=:none)
    @test length(incomplete_plot.pair_segments[]) == 6
    @test length(incomplete_plot.sample_values[]) == 7
    _,_,overall_plot = sridge(groups,values)
    @test isempty(overall_plot.mark_labels[])
    @test occursin("ANOVA",overall_plot.sample_count_label[])
    original_result = overall_plot.stat_context[].stats
    overall_plot.report = :none
    overall_plot.show_n = false
    @test isempty(overall_plot.sample_count_label[])
    @test overall_plot.stat_context[].stats === original_result
end

@testset "Correlation, AoG, and marginal sample identity" begin
    horizontal = [1.,2,3,4,5,6]
    vertical = [1.,3,2,5,4,7]
    result = compute_correlation(horizontal,vertical)
    @test only(result.analysis.overall).estimate ≈ cor(horizontal,vertical)
    @test test_info(:pearson).kind == :correlation
    @test nrow(list_tests(kind=:correlation)) == 2
    @test AsteroG._average_ranks([3.,1,1,4]) == [3,1.5,1.5,4]
    ranked = compute_correlation(horizontal,vertical; test=:spearman)
    @test ismissing(only(ranked.analysis.overall).confint)
    @test_throws ArgumentError compute_correlation(ones(6),vertical)
    @test_throws ArgumentError compute_correlation(horizontal,vertical; test=:welch_t)
    @test_throws ArgumentError compute_correlation(horizontal,vertical; test_options=Dict())
    register_test!(:directional_correlation,TestAdapter(kind=:correlation,alternatives=(:greater,),
        run=(samples,options)->nothing,summarize=(backend,options)->(;pvalue=0.5)))
    try
        @test_throws ArgumentError compute_correlation(horizontal,vertical; test=:directional_correlation)
    finally
        unregister_test!(:directional_correlation)
    end
    @test_throws ArgumentError compute_stats(repeat([1,2],inner=3),vertical; test=:pearson)
    incomplete = compute_correlation([missing;horizontal],[8.;vertical])
    @test incomplete.rows == 2:7
    @test only(incomplete.analysis.counts) == 6
    figure, axis, plot = sscatter(horizontal,vertical; result)
    @test statistical_results(plot; format=:raw) === result
    previous = plot.stat_context[].stats
    plot.report = :detailed
    @test plot.stat_context[].stats === previous
    table = DataFrame(x=repeat(horizontal,2),y=repeat(vertical,2),panel=repeat(["A","B"],inner=6))
    spec = data(table)*mapping(:x,:y; col=:panel)*sigmark(test=:spearman)
    collection = analysis(spec)
    @test length(collection) == 2
    @test collection[(col="B",)].rows == 7:12
    @test draw(spec*visual(SScatter)) !== nothing
    @test draw(spec*visual(SScatter,result=collection)) !== nothing
    reused = analysis(data(table)*mapping(:x,:y; col=:panel)*sigmark(result=collection))
    @test reused[(col="B",)] === collection[(col="B",)]
    colored = data(table)*mapping(:x,:y; color=:panel)*sigmark(test=:pearson)
    @test draw(colored*visual(SScatter,result=analysis(colored))) !== nothing
    for marginal in (:histogram,:density,:ecdf,:box,:rug,:none)
        panel = sscatterstats([missing;horizontal],[8.;vertical]; marginal_x=marginal,marginal_y=marginal)
        @test panel.result.rows == 2:7
        @test statistical_results(panel.plots.center; format=:raw) === panel.result
    end
end
end
