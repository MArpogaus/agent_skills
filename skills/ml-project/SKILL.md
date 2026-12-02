---
name: ml-project
description: >
  Research ML project conventions: DVC or Snakemake pipeline
  orchestration, MLflow experiment tracking, HPO study logs,
  paper-oriented code structure, per-target model configs, and
  reproducible figure generation. Use when setting up or changing the
  experiment code of a research project, or in a repo with `dvc.yaml`,
  `Snakefile`, `params.yaml` or an `mlruns/` directory.
license: MIT
compatibility: claude-code opencode
metadata: {stack: ml, requires: [dev-conventions, git-conventions, python-dev]}
---

# Skill: ML Research Projects

## Hard rules

- Scripts read CLI arguments only, never `params.yaml`. The pipeline
  interpolates each global parameter into the command, for example
  `--max-epochs ${train.max_epochs}`. The per-target file is the one
  exception. Pass it as `--config params/${item}.yaml`.
- `params.yaml` and the pipeline file (`dvc.yaml` or `Snakefile`) are
  the single source of truth. Write no wrapper scripts (`train.sh`)
  around them.
- Never tune the seed. Keep it fixed and fix a bad fit with the
  hyperparameters.
- Never delete an experiment variant (a pipeline entry or its config
  file) or change what its name means. Tuning the values in
  `params/<target>.yaml` is allowed.
- Never regenerate `data/` to make a failing test pass.
- Docs describe the method and how to run it. Results live in result
  files, reports and slides, not in docs.
- Generate every replication table from the result files and
  `truth.json`. Never type one.

Read `reference.md` for the templates and the Snakemake details.

## Project structure

```
<project>/
├── data/
│   ├── raw/                 # input (`dvc add data/raw`)
│   └── processed/           # pipeline stage outputs
├── results/                 # experiment outputs
├── figures/                 # Paper figures (committed)
├── logs/                    # Training logs (gitignored)
├── mlruns/                  # MLflow runs (gitignored)
├── scripts/                 # CLI entry points
│   ├── prepare_features.py
│   ├── split_data.py
│   ├── train.py
│   ├── evaluate.py
│   └── hpo.py
├── src/<package>/           # at most 5 modules besides __init__.py
│   ├── data.py              # Data loading / preprocessing
│   ├── distributions.py     # Custom distribution definitions
│   ├── models.py            # Model builders
│   ├── simulations.py       # numpy-only DGPs with known truth
│   └── utils.py             # I/O helpers, logging, config
├── test/                    # README.md, conftest.py, test_*.py
├── params/<target>.yaml     # Per-target hyperparameters
├── params.yaml              # Global pipeline params
├── dvc.yaml                 # or Snakefile
├── dvc.lock                 # Locked pipeline (committed)
├── hpo_study.md             # HPO phase log
├── pyproject.toml           # (see python-dev skill)
├── .pre-commit-config.yaml  # (see git-conventions skill)
└── README.org               # Paper reference + reproduction guide
```

Scripts are thin CLI wrappers that call package functions. Use
`argparse`. Scripts never import from other scripts and have no mode
switches (`dev-conventions`, "1. Design principles"). Each variant
gets its own config file or pipeline entry (template: `reference.md`,
"CLI script template").

Register custom distributions or layers into third-party libraries in
`src/<package>/__init__.py`, so that the patch runs once at import,
before any model code (template in `reference.md`).

## Pipeline: DVC or Snakemake

DVC is the default. Snakemake is the alternative; its Snakefile in
`reference.md` is an unproven sketch. One project uses one of them.
Both run each stage per target (DVC `foreach ${targets}`, Snakemake
`expand`). Intermediate outputs are Feather files
(`pd.read_feather`, `DataFrame.to_feather`).

- `params.yaml` holds the global values: `targets`, `data`, `split`
  (with the seed) and `train`. Per-target values live only in
  `params/<target>.yaml` (`model:` and `train:` keys).
- Each stage lists its script and its inputs as dependencies. Each
  stage lists the `params.yaml` keys it reads, so that a change
  reruns it. The per-target file goes under `params:`, not `deps:`
  (DVC: `- params/${item}.yaml:`).
- Templates: `reference.md`, "dvc.yaml", "Snakefile" and
  "params files".

## Experiment tracking with MLflow

### Logging from a training script

`outdir` is `results/<target>`. The logged artifacts are the stage
`outs` of `dvc.yaml`.

```python
import mlflow
import numpy as np


def train(
    target: str, config: dict, n_epochs: int, outdir: str
) -> dict[str, float]:
    """Train and return the metrics."""
    mlflow.set_tag("target", target)
    mlflow.log_params(config["model"])

    losses, val_losses = [], []
    for epoch in range(n_epochs):
        losses.append(train_step(...))
        val_losses.append(validation_step(...))
        mlflow.log_metrics(
            {"loss": losses[-1], "val_loss": val_losses[-1]},
            step=epoch,
        )

    best_epoch = int(np.argmin(val_losses))
    metrics = {
        "min_val_loss": val_losses[best_epoch],
        "min_loss": min(losses),
        "best_epoch": best_epoch,
    }
    mlflow.log_metrics(metrics)
    mlflow.log_artifacts(f"{outdir}/model", artifact_path="model")
    return metrics
```

## HPO study structure

Document hyperparameter optimisation as a structured log in
`hpo_study.md`: one section per phase, each with a goal, a table of
runs and the winner (template: `reference.md`, "HPO study template").
The autonomous loop uses `auto-hpo-studies`.

- Manual studies: one phase per commit with message
  `feat(hpo): <target> phase <N>: <summary>`.
- The commit body includes the markdown table from `hpo_study.md`.
- Delete the outputs of discarded runs (`rm -r results/<target>_v2`).
  Their pipeline entry and config file stay (hard rules).
  Run `PATH=$PWD/.venv/bin:$PATH dvc gc -w` only after the user agrees.

## Validating research code

"It runs without error" is not a test. Research code needs a
reference to be wrong against. Build one.

### Simulate with known ground truth

Write the data-generating process yourself, in **numpy only**, with
no import of the model under test. Ship each frozen dataset with the
truth beside it:

```
data/raw/<dgp-name>/
├── obs.csv        # frozen sample
└── truth.json     # the true parameters / effects of the generator
```

Give every generator a CLI that regenerates its own folder from a
fixed seed. Tests and scripts look a DGP up by name with
`getattr(<package>.simulations, name)`.

### Frozen data is a contract

- Tests assert each CSV regenerates **bit-identically** from its
  stored seed. Else the data drifts away from `truth.json`.
- A new seed or changed equations means a **new folder**, never an
  in-place edit. Old results keep pointing at old data.

### Order tests by how much trust they carry

1. **Mathematical identities**: must hold by the maths, with no
   reference implementation: a transform inverts, a likelihood
   decomposes, a distributional claim survives a KS test.
2. **Equivalence to independent implementations**: when a special
   case *is* a classical model, it must match software by other
   authors in another language (`statsmodels`, R). Commit the reference
   output so the suite runs without R installed.
3. **Known-truth recovery**: the generator's true parameters,
   effects and counterfactuals.
4. **Frozen-data contracts**: the regeneration checks above.
5. **Stability guards**: one test for each fixed regression, with
   the symptom in its docstring.

### Tolerances that catch regressions

A ground-truth bound is for regressions, not for precision claims.

- Set a bound to 1.5 to 4 times the error measured on this machine.
  Below 1.5 times, it fails on another machine for no reason. Above 4
  times, it catches nothing. A deliberately wide bound carries a
  `"why"` note.
- After a change that moves numbers, re-run **every** affected
  variant. Re-pin all centres from that run, not only the ones that
  failed.
- Put a precision claim into its own tight metric.

### Seeds and replicates

The spread over seeds is optimisation noise. One data set, however
many seeds, does not show that a method recovers a known truth. Such a
claim needs a simulation study with many replicate data sets (ADEMP:
Morris, White and Crowther 2019). Report the bias with its Monte
Carlo standard error, the empirical standard error, the RMSE and the
coverage.

### Replication tables

A script writes each replication table between marker comments
(`reference.md`, "Replication tables"). Never edit inside the markers.

- A pre-push hook runs the replications and gates the push. Define
  the hook as `git-conventions` says ("Pre-commit hooks").
- CI reruns the replications as a check. It uploads nothing.

### Configs and names

- Experiment configs write every option out (see `dev-conventions`,
  "1. Design principles").
- Names follow the notation of the paper.

### test/README.md

Document what the suite guarantees, not how to run it. List the
five kinds of test and a file-by-file table. State **how each
reference number was obtained**: by construction, analytically,
by Monte Carlo from the generator, or from other software.

## Paper-oriented code structure

All paper figures live in `figures/` at the repo root. Each figure
has a script in `scripts/` that follows `python-dev` ("Figures").
Its `__main__` block saves the figure into `figures/`.

`README.org` holds the paper summary, the BibTeX reference and a
"Reproducing results" section with the commands `dvc pull` and
`dvc repro` (Snakemake: `snakemake --cores <n>`).

---

## Required skills

This skill assumes the following prerequisite skills are loaded.
Use the `Skill` tool (opencode: `skill`) to load them before using this one:

- **dev-conventions**: design principles, verification, review
  loop, code and documentation style.
- **git-conventions**: two-branch flow, conventional commits,
  pre-commit hooks, tagging and releases.
- **python-dev**: Python project structure, pyproject.toml, ruff,
  NumPy docstrings, pytest, figures.
