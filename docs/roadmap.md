# Development roadmap

Prioritize MoonBit users' daily work: ease of use, correctness and reliable
builds. The [compatibility matrix](stylex-compatibility.md) separates upstream
concepts from implemented subsets. These milestones assign no release date.

## 0.2.0 delivered capabilities

- Maintain a source-backed compatibility matrix and review relevant upstream
  main fixes without changing the pinned 0.19.2 release oracle implicitly.
- Add six reviewed CSS properties: isolation, vertical alignment, white-space,
  text wrapping, will-change hints and variable-font axes. Preserve ordered
  fallbacks, Clear, typed conditions and exact component contracts.
- Provide explicit Color/Length/Number Token and Slot registration with
  inheritance control, independent initial values, canonical artifact records
  and cross-module collision checks. Keep unregistered variables unchanged.
- Exercise authoring, invalid input, artifact regeneration and consumption in
  repository examples and tests. Browser acceptance covers computed values,
  registration inheritance, invalid-value fallback and interpolation.
- Align interfaces, API baseline, artifact v15, property metadata v18, source
  versions and measured release reports. Apply the existing validation gates
  to each release; [current status](current-status.md) records implemented and
  published versions.

## 0.3.0 delivered capabilities

- Moon-installed native CLI with ownership-safe init/upgrade and structured diagnostics.
- Native generation, maintenance, build, HTTP development server and file watching.
- MoonBit browser inspector, CSS source maps, binary public assets and failure recovery.
- Node-free default validation with separate required extended standards, oracle and browser checks.
- Schema v5 native cache measurements while preserving public library interfaces.

## 0.4.0 source capabilities

- Typed Token values, conditional Theme branches and derived cross-package expressions.
- v15 dependency bundles with owner-aware linking, category checks and cycle diagnostics.
- Browser validation for system and manual themes, print fallbacks and the 319px/320px container boundary.

## Themes and measured build quality

The Git source implements ordered media, supports and container branches on
defaults and theme overrides. Aliases, math and color expressions retain typed
references through leaf-first v15 extraction. A shared palette, a button package
and a Rabbita application exercise local overrides and scoped recomputation.
See [authoring](authoring.md#design-tokens) and the [artifact contract](artifact-schema-v15.md).

Regression coverage includes nested conditions, missing and cyclic dependencies,
four backends, and computed colors and spacing in three browsers.

Profile deduplication, sorting and invalidation before optimization. Existing
performance gates measure 100, 6,000 and 10,000-rule workloads and a 1,200-token
fan-out workload. The latter records full extraction, cached extraction and a
base-value edit with separate compile and extraction wall times. Change data structures only with
equivalent-output tests and paired measurements showing an improvement.

## Later evaluation

Evaluate unused-token elimination and explicit global layer ordering after the
theme dependency graph is reliable. Both need cross-module and dynamic-value
evidence; per-declaration layers already exist. Additional CSS grammars and
registration categories need reviewed value types and browser acceptance.
React, JSX/TSX and atoms remain outside the authoring target. Rabbita remains
Tier-1; Luna remains experimental until a separate support decision.

## Related styling systems

Research topics:

| Reference | Areas to evaluate |
| --- | --- |
| StyleX | Composition, cross-component overrides, typed style props |
| Panda CSS | Design tokens, multi-part slot recipes, layout helpers |
| vanilla-extract, Sprinkles, Recipes | Reusable typed style modules and optional authoring extensions |

Compare each idea against concrete MoonBit tasks: a token-based button with
size/intent/disabled variants, a multi-part card, or a theme shared across
component packages. Determine whether existing values, recipes, contracts, and
ordinary MoonBit helpers already solve the problem.

Any proposal must record the actual gap, user benefit, a MoonBit API sketch,
effects on extraction/runtime/package boundaries, maintenance cost, and
schema or migration implications. Output-size or performance claims require
equivalent workloads and measurements. Recommend adopt, adapt, defer, or reject.

An accepted proposal needs separate scope, acceptance criteria, and tests. It
must preserve MoonBit-only authoring, the single Rule/IR extraction path,
framework-neutral core/runtime, and the [support policy](api-stability.md).
This roadmap does not relax the current release gates.
