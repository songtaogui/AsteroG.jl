# Two Samples: Independent and Paired Comparisons

Unlike a [one-sample reference](one-sample.md), a second measured group brings its own uncertainty. The first decision is whether the observations are independent or matched by subject, not whether to use boxes or violins. We will express both designs before moving to [several groups](multiple-groups.md).

Use `:welch_t` for an independent mean comparison without an equal-variance
assumption, or `:student_t` when that assumption is part of your design.
`:mann_whitney` uses ranks; it is not a universal test of medians under arbitrary
distributional differences.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
table = DataFrame(group=repeat(["Control", "Treatment"], inner=8),
    value=[1.1, 2, 2.8, 3, 4.2, 5, 5.4, 7, 2.4, 3.5, 3.8, 5, 6.2, 6.8, 7.2, 9])
independent = compute_stats(table.group, table.value; test=:welch_t,
    order=["Control", "Treatment"], alternative=:less)
statistical_table(independent)
```

The explicit order determines the first-minus-second difference and the direction
of the hypothesis. Reversing labels is not merely rearranging the picture.

## Matching is a design choice

For a paired test, declare both `paired=true` and the subject identity. Repeated
rows from the same subject are not independent observations just because they
appear in separate groups.

```@example lesson
paired = DataFrame(group=repeat(["Before", "After"], inner=8),
    subject=repeat(1:8, 2),
    value=[4., 5, 3, 7, 8, 6, 9, 5, 5.1, 6.8, 4.5, 7.4, 9.2, 8.1, 9.8, 6.3])
paired = paired[reverse(axes(paired, 1)), :]
result = compute_stats(paired.group, paired.value;
    test=:paired_t, paired=true, id=paired.subject, order=["Before", "After"])
statistical_table(result)
```

Shuffling rows does not destroy the matching because IDs determine it. Duplicate
IDs within a group are ambiguous and rejected. Inspect paired sample counts and
row provenance, especially after missing-value handling.

Other paired choices are `:wilcoxon_signed_rank` and `:paired_sign`. They test
different properties of matched differences; switching methods is a statistical
decision rather than an attempt to obtain a smaller p-value.

For AoG, numeric identifiers should be mapped as categorical identities:
`mapping(:group, :value; id=:subject => nonnumeric)`. Add facets for independent
panel families, as demonstrated in [partitions](partitions.md).

## Connect Matched Observations, Not Arbitrary Rows

Once matching is explicit, the same IDs can connect the displayed observations.
The connection follows each point's actual jitter/swarm position; it is not a
line between unjittered category centers.

```@example lesson
figure, axis, plot = sbeeswarm(paired.group, paired.value;
    paired=true, id=paired.subject, order=["Before","After"],
    connect_pairs=true, algorithm=:uniform, seed=23,
    label_format=:pvalue, pair_color=(:gray40,0.45),
    axis=(xticks=(1:2,["Before","After"]),ylabel="Response"),
    figure=(size=(760,500),))
save("paired-lines.svg",figure)
nothing # hide
```

![Subject-matched connections follow the displayed jittered observations](paired-lines.svg)

This option is available on `SBeeSwarm` and `SBarSwarm`. It requires paired
inference and explicit IDs, including when `result` is supplied. Incomplete
observations remain visible but receive no invented connection. With several
groups, only the requested comparisons are connected; adjacent comparisons need
an explicit order. Facets and conditional families are never linked together.

When reusing a sample result, preserve its original observations and subject IDs.
Sample-result validation checks group keys/counts, not equivalence of a newly
supplied matching scheme; a different assignment of IDs can describe a different
experiment even when all group sizes stay unchanged.

**Pairwise is not paired.** Independent A/B comparisons do not establish a
subject-level correspondence. See [sample-size semantics](reporting.md) for why
`n_obs` and `n_pairs` can legitimately differ on the same figure.
