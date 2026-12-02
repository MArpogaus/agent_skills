# ML project: reference

Read the section that `SKILL.md` names.

## `__init__.py` template

```python
"""<One-line package summary>."""

# Importing the module registers the custom distributions upstream.
from <package> import distributions  # noqa: F401
```

## params files

`params.yaml` (global):

```yaml
targets: [<target-a>, <target-b>]

data:
  raw_path: data/raw
  processed_path: data/processed

split:
  train_ratio: 0.7
  val_ratio: 0.15
  test_ratio: 0.15
  seed: 42

train:
  max_epochs: 500
  patience: 50
  batch_size: 256
```

`params/<target>.yaml` (per target):

```yaml
model:
  architecture: mlp
  n_layers: 4
  hidden_units: [64, 64]
  activation: relu
  dropout_rate: 0.1

train:
  learning_rate: 0.001
  lr_schedule: cosine_decay
  optimizer: adam
```

## dvc.yaml

```yaml
stages:
  prepare_features:
    foreach: ${targets}
    do:
      cmd: >-
        python scripts/prepare_features.py --target ${item}
        --input ${data.raw_path} --output ${data.processed_path}/${item}
      deps:
      - ${data.raw_path}
      - scripts/prepare_features.py
      params:
      - data
      outs:
      - ${data.processed_path}/${item}/features.feather

  split_data:
    foreach: ${targets}
    do:
      cmd: >-
        python scripts/split_data.py
        --input ${data.processed_path}/${item}/features.feather
        --outdir ${data.processed_path}/${item}
        --train-ratio ${split.train_ratio} --val-ratio ${split.val_ratio}
        --test-ratio ${split.test_ratio} --seed ${split.seed}
      deps:
      - ${data.processed_path}/${item}/features.feather
      - scripts/split_data.py
      params:
      - split
      outs:
      - ${data.processed_path}/${item}/train.feather
      - ${data.processed_path}/${item}/val.feather
      - ${data.processed_path}/${item}/test.feather

  train:
    foreach: ${targets}
    do:
      cmd: >-
        python scripts/train.py --target ${item}
        --config params/${item}.yaml
        --train-data ${data.processed_path}/${item}/train.feather
        --val-data ${data.processed_path}/${item}/val.feather
        --max-epochs ${train.max_epochs} --patience ${train.patience}
        --batch-size ${train.batch_size}
        --outdir results/${item}
      deps:
      - ${data.processed_path}/${item}/train.feather
      - ${data.processed_path}/${item}/val.feather
      - scripts/train.py
      - src/<package>/models.py
      params:
      - train
      - params/${item}.yaml:
      outs:
      - results/${item}/model
      metrics:
      - results/${item}/metrics.json:
          cache: false
```

## Snakefile

```python
configfile: "params.yaml"
TARGETS = config["targets"]

rule all:
    input: expand("results/{target}/metrics.json", target=TARGETS)

rule train:
    input:
        train="data/processed/{target}/train.feather",
        val="data/processed/{target}/val.feather",
        script="scripts/train.py",
        cfg="params/{target}.yaml",
    params:
        train=config["train"],
    output:
        "results/{target}/metrics.json",
        "results/{target}/history.csv",
    shell:
        "python scripts/train.py --target {wildcards.target} "
        "--config {input.cfg} --train-data {input.train} "
        "--val-data {input.val} "
        "--max-epochs {params.train[max_epochs]} "
        "--patience {params.train[patience]} "
        "--batch-size {params.train[batch_size]} "
        "--outdir results/{wildcards.target}"
```

- `params:` values rerun the rule when they change.
- Wrap an input in `ancient()` when its modification time must not
  trigger a rerun.
- Put a guard (for example the dirty-tree check) in `onstart:` and
  skip it in dry runs (`workflow.dryrun`).
- Pass a boolean as `--config x=True`.

## track.py

```python
import argparse
import json
import subprocess
from pathlib import Path

import mlflow
import pandas as pd
import yaml


def git(*args: str) -> str:
    return subprocess.run(
        ["git", *args], capture_output=True, text=True, check=True
    ).stdout.strip()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--results", type=Path, default=Path("results"))
    parser.add_argument("--allow-dirty", action="store_true")
    args = parser.parse_args()

    commit = git("rev-parse", "HEAD")
    dirty = bool(git("status", "--porcelain"))
    if dirty and not args.allow_dirty:
        raise SystemExit("dirty tree: commit or pass --allow-dirty")

    mlflow.set_tracking_uri("sqlite:///mlflow.db")
    for folder in sorted(p for p in args.results.iterdir() if p.is_dir()):
        config = yaml.safe_load(Path(f"params/{folder.name}.yaml").read_text())
        with mlflow.start_run(run_name=folder.name):
            mlflow.set_tags(
                {"target": folder.name, "commit": commit, "dirty": int(dirty)}
            )
            mlflow.log_params(config["model"])
            mlflow.log_metrics(json.loads((folder / "metrics.json").read_text()))
            history = pd.read_csv(folder / "history.csv")
            for step, row in history.iterrows():
                mlflow.log_metrics(row.to_dict(), step=int(step))
            mlflow.log_artifacts(str(folder / "model"), artifact_path="model")


if __name__ == "__main__":
    main()
```

Run it after each pipeline call. For nested result folders, call
`start_run(nested=True)` for each level so the run tree mirrors the
folders.

## Tracking store

- Delete the marker files of logged runs together with the tracking
  store. Else a rerun sees the marker, skips the logging and fails
  against the empty store.

## HPO study template

```markdown
# HPO Study: `<model-type>` on `<dataset>`

## Phase 1: Constant LR sweep

**Objective:** Find optimal learning rate for the base architecture.

| Run | learning_rate | n_layers    | val_loss | Notes |
|-----|---------------|-------------|----------|-------|
| 1   | 1e-2          | 4           | 0.452    | diverges after 100 epochs |
| 2   | 3e-4          | 4           | **0.198** | best so far               |

**Winner:** `learning_rate = 3e-4`

## Phase 2: ...
```

## Replication tables

Place each generated table between two marker comments:

```markdown
<!-- BEGIN table:<name> -->
<!-- END table:<name> -->
```

The script reads `results/**/metrics.json` and `truth.json` and
replaces the text between the markers. The pre-push hook runs the
script and fails when the file changes.

## CLI script template

```python
import argparse
from pathlib import Path

from <package>.data import prepare_features


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--target", required=True)
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    prepare_features(args.input, args.output, target=args.target)


if __name__ == "__main__":
    main()
```
