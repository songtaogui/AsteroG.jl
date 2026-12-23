using AsteroG, CairoMakie, SwarmMakie

groups = repeat([1, 2], inner=12)
dodge = repeat(["before", "after"], inner=6, outer=2)
responses = vcat(collect(1.:6.), collect(4.:9.), collect(8.:13.), collect(12.:17.))
colors = [key == "before" ? :steelblue : :orange for key in dodge]
counts = [30 10 15; 12 33 10; 20 18 17]
sample_test = :tukey

figure = Figure(size=(1200, 780))
axis = Axis(figure[1, 1], title="Boxplot: dodge + log + bracket", yscale=log10)
sboxplot!(axis, groups, responses; test=sample_test, dodge, compare=:dodge,
    color=colors, bracket=(style=:curly, fontsize=18))

axis = Axis(figure[1, 2], title="Rainclouds: conditional CLD")
srainclouds!(axis, groups, responses; test=sample_test, dodge, compare=:dodge,
    color=colors, marks=:cld)

axis = Axis(figure[1, 3], title="Bar + swarm + SEM")
sbarswarm!(axis, groups, responses; test=sample_test, dodge, compare=:dodge, color=colors)

axis = Axis(figure[2, 1], title="Count heatmap: cell tests")
sheatmap!(axis, counts; test=:asr_bonferroni, show_ns=true, mark_color=:white)

axis = Axis(figure[2, 2], title="Proportions: component CLD")
sproportion!(axis, counts; cld=true)

axis = Axis(figure[2, 3], title="Bipartite Sankey: cell tests")
ssankey!(axis, counts; test=:asr_bonferroni, show_ns=true)

figure
