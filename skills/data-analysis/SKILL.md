---
name: data-analysis
description: >
  Exploratory analysis of a tabular data export for a client: anonymized
  working copy, data quality, keys, question-per-cell notebooks, slides
  from notebooks, a model ladder with one change per model file,
  cross-validation folds as data, scale-free scores, reader-friendly
  client reports and questions to the data owner. Use when the user asks
  to analyse, clean or model a customer export, or to build an analysis
  notebook, report or slides from it.
license: MIT
compatibility: claude-code opencode
metadata: {stack: python statistics notebooks, requires: [dev-conventions, python-dev]}
---

# Skill: Data Analysis

This skill covers the analysis of one tabular export for a client.
Notebook and figure code follow `python-dev` ("Notebooks", "Figures").
Confidential data follows `dev-conventions` ("6.
Sandbox and environment safety", Confidential data).

## Hard rules

- Anonymize first. A script writes the working copy. Read only that
  copy; before it exists, only the schema and aggregates.
- Work in the order of the next section. Do not model before the keys
  and the meaning of the values are settled.
- Each model changes exactly one thing against its predecessor and
  lives in its own file. An existing model file gets only bug fixes.
- Write the cross-validation folds once, as a file. Never draw folds
  per run.
- Every notebook cell answers one question. Claim only what the cell
  checks.
- Rebuild slides after every change and check them in a headless browser
  with reveal.js loaded.
- Send the data owner at most six questions, each with its number from
  the data.

## Setup

- The repo has no package. Use `[dependency-groups]` in `pyproject.toml`
  without a `[project]` table. Write `README.md`, not `README.org`.
- Keep the raw export and the anonymized copy in ignored data folders.
- The anonymization script drops names and replaces identifiers by
  codes.
- Test every plot on a synthetic export with the same schema before it
  runs on real data.

## Order of work

1. Anonymize.
2. Data quality: missing values, duplicates, cleanup.
3. Topology: the hierarchy of keys.
4. Meaning of the values.
5. Target and features (X and Y).
6. The model ladder.

Prediction stays in a separate parked notebook until the analysis is
done.

## Keys and values

- State the key of every level and test it: duplicates, partial
  deliveries.
- Count rows and entities separately. Label which one a number counts.
- Before modelling, check what a zero means (not done, not recorded,
  rounded away) and the rounding of each value column.

## Notebook form

- A results report is a living document of decisions. Order: imports,
  settings, helpers, data, then one `###` per decision step. Put no
  overview table at the top.
- A model or spec appears first in the step that introduces it
  (formula, DAG, why).
- Each step ends with `Decision: ... Reason: ...`. Markdown holds no
  other result numbers or interpretation.
- Exploration notebooks: one numbered question per markdown cell. The
  next code cell answers it with one clear output. Keep markdown short
  and do not refer to question numbers.
- Put the questions to the data owner at the end.
- Plots: one axes per cell, a fixed width constant, title, axis labels,
  legend, and counts on bars. Prefer readable classes to log axes. Use
  one helper for counted bars.

## Slides from notebooks

- Build with `nbconvert --to slides`. One slide per question. Skip the
  setup cells. Only the output scrolls.
- Build a side menu and a breadcrumb from the headings.
- The check needs network access for reveal.js (CDN). Without it, the
  measured heights are wrong. Check font, menu and breadcrumb as well as
  heights.
- Headless Chromium setup: `sandbox-env`, reference.md, "Headless
  Chromium (Playwright)".

## Model ladder

- Order: null model, then one effect at a time, simplest first. All
  steps use the same data.
- Per model: run, evaluate in the results notebook, decide, then write
  the next model.
- Folds: write them next to the cleaned data (`data/clean/folds.csv`),
  split by the unit that the model predicts. Pass the file to every
  cross-validation run.
- Scores: report one scale-free score, the negative log-likelihood per
  row from the joint density of one prediction unit, plus the CRPS in
  the unit of
  the data. Do not report an elpd sum.
- Compare steps on the held-out folds of the folds file.

## Model section

Every model section holds, in this order:

1. The mathematics, with one plain sentence per symbol.
2. A run table.
3. A posterior predictive check.
4. PIT and reliability plots, one line per fold.

Intro slides explain each metric and plot with a synthetic example of
a good and a bad case.

## Client reports

- Readers are engineers with basic statistics. Put the intuition first.
- Give each section a key message. Add a glossary.

---

## Required skills

This skill assumes the following prerequisite skills are loaded.
Use the `Skill` tool (opencode: `skill`) to load them before using this one:

- **dev-conventions**: confidential data, style, verification.
- **python-dev**: notebooks, figures, uv and the environment.
