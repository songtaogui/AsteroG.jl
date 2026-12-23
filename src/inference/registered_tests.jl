# src/inference/registered_tests.jl

#=========== TEST INFO REGISTRIES ===========#

const TESTS = Dict{Symbol, TestInfo}(
    :ttest1 => TestInfo(
        name = "One-Sample T-Test",
        desc = "Tests if sample mean differs from a reference value (mu)",
        func = OneSampleTTest,
        cate = :onesample,
        data = :numeric,
        group = nothing,
        mingroup = 1,
        stat = :t
    ),
    :ztest1 => TestInfo(
        name = "One-Sample Z-Test",
        desc = "Tests if sample mean differs from a reference value (mu) with known population variance",
        func = OneSampleZTest,
        cate = :onesample,
        data = :numeric,
        group = nothing,
        mingroup = 1,
        stat = :z
    ),
    :sign => TestInfo(
        name = "Sign Test",
        desc = "Non-parametric test for median difference from a reference value",
        func = SignTest,
        cate = :onesample,
        data = :numeric,
        group = nothing,
        mingroup = 1,
        stat = :x
    ),
    :signrank => TestInfo(
        name = "Wilcoxon Signed-Rank Test",
        desc = "Non-parametric test for symmetric distribution around zero",
        func = SignedRankTest,
        cate = :onesample,
        data = :numeric,
        group = nothing,
        mingroup = 1,
        stat = :W
    ),
    :binom => TestInfo(
        name = "Binomial Test",
        desc = "Tests if proportion differs from a reference value",
        func = BinomialTest,
        cate = :onesample,
        data = :binary,
        group = nothing,
        mingroup = 1,
        stat = nothing
    ),
    :ttest => TestInfo(
        name = "Independent T-Test (Equal Variance)",
        desc = "Compares means of two independent groups assuming equal variance",
        func = EqualVarianceTTest,
        cate = :twosample,
        data = :numeric,
        group = :categorical,
        mingroup = 2,
        stat = :t
    ),
    :wttest => TestInfo(
        name = "Welch's T-Test (Unequal Variance)",
        desc = "Compares means of two independent groups without assuming equal variance",
        func = UnequalVarianceTTest,
        cate = :twosample,
        data = :numeric,
        group = :categorical,
        mingroup = 2,
        stat = :t
    ),
    :ftest => TestInfo(
        name = "F-Test for Equality of Variances",
        desc = "Tests if two groups have equal variances",
        func = VarianceFTest,
        cate = :twosample,
        data = :numeric,
        group = :categorical,
        mingroup = 2,
        stat = :F
    ),
    :mwu => TestInfo(
        name = "Mann-Whitney U Test",
        desc = "Non-parametric test for difference in distributions between two groups",
        func = MannWhitneyUTest,
        cate = :twosample,
        data = :numeric,
        group = :categorical,
        mingroup = 2,
        stat = :U
    ),
    :ks2 => TestInfo(
        name = "Two-Sample Kolmogorov-Smirnov Test",
        desc = "Tests if two samples come from the same distribution",
        func = ApproximateTwoSampleKSTest,
        cate = :twosample,
        data = :numeric,
        group = :categorical,
        mingroup = 2,
        stat = :δ
    ),
    :anova => TestInfo(
        name = "One-Way ANOVA",
        desc = "Tests if means differ across multiple groups (assumes equal variance)",
        func = OneWayANOVATest,
        cate = :multisample,
        data = :numeric,
        group = :categorical,
        mingroup = 3,
        stat = :F,
        posthoc = :tukey
    ),
    :wanova => TestInfo(
        name = "Welch's ANOVA",
        desc = "Tests if means differ across multiple groups without assuming equal variance",
        func = WelchANOVATest,
        cate = :multisample,
        data = :numeric,
        group = :categorical,
        mingroup = 3,
        stat = :F,
        posthoc = :tamhane
    ),
    :levene => TestInfo(
        name = "Levene's Test",
        desc = "Tests for equality of variances across multiple groups",
        func = LeveneTest,
        cate = :multisample,
        data = :numeric,
        group = :categorical,
        mingroup = 2,
        stat = :stat
    ),
    :brown => TestInfo(
        name = "Brown-Forsythe Test",
        desc = "Robust test for equality of variances (uses median)",
        func = BrownForsytheTest,
        cate = :multisample,
        data = :numeric,
        group = :categorical,
        mingroup = 2,
        stat = :stat
    ),
    :fligner => TestInfo(
        name = "Fligner-Killeen Test",
        desc = "Non-parametric test for equality of variances",
        func = FlignerKilleenTest,
        cate = :multisample,
        data = :numeric,
        group = :categorical,
        mingroup = 2,
        stat = :stat
    ),
    :kruskal => TestInfo(
        name = "Kruskal-Wallis Test",
        desc = "Non-parametric test for differences across multiple groups",
        func = KruskalWallisTest,
        cate = :multisample,
        data = :numeric,
        group = :categorical,
        mingroup = 3,
        stat = :H,
        posthoc = :dunn_bonferroni
    ),
    :chisq => TestInfo(
        name = "Chi-Square Test of Independence",
        desc = "Tests association between two categorical variables",
        func = ChisqTest,
        cate = :contingency,
        data = :categorical,
        group = :categorical,
        mingroup = 2,
        stat = :stat,
        posthoc = :chisq
    ),
    :fisher => TestInfo(
        name = "Fisher's Exact Test",
        desc = "Exact test for 2x2 contingency tables",
        func = FisherExactTest,
        cate = :contingency,
        data = :categorical,
        group = :categorical,
        mingroup = 2,
        stat = [:stat, :ω],
        posthoc = :fisher
    ),
    :fisherrxc => TestInfo(
        name = "Fisher's Exact Test (R×C)",
        desc = "Exact test for larger contingency tables",
        func = FisherExactTestRxC,
        cate = :contingency,
        data = :categorical,
        group = :categorical,
        mingroup = 2,
        stat = [:stat, :ω],
        posthoc = :fisher
    ),
    :jtt => TestInfo(
        name = "Jonckheere-Terpstra Test",
        desc = "Tests for ordered differences across groups (trend test)",
        func = JonckheereTerpstraTest,
        cate = :trend,
        data = :numeric,
        group = :ordered,
        mingroup = 3,
        stat = :stat
    ),
    :catt => TestInfo(
        name = "Cochran-Armitage Trend Test",
        desc = "Tests for linear trend in proportions across ordered groups",
        func = CochranArmitageTest,
        cate = :trend,
        data = :binary,
        group = :ordered,
        mingroup = 3,
        stat = :stat
    ),
    :lbl => TestInfo(
        name = "Linear-by-Linear Association Test",
        desc = "Tests for linear association in ordered contingency tables",
        func = LinearByLinearTest,
        cate = :trend,
        data = :ordered,
        group = :ordered,
        mingroup = 2,
        stat = :stat
    ),
)

