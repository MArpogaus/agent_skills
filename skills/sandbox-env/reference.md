# Reference: sandbox-env recipes

## R and CRAN

```
micromamba create -y -n r -c conda-forge r-base c-compiler cxx-compiler fortran-compiler make cmake
micromamba run -n r Rscript -e 'install.packages("<pkg>", repos = "https://cloud.r-project.org")'
```

The compilers, `make` and `cmake` build the packages that ship C or
C++ code.

## Stan

`micromamba create -y -n stan -c conda-forge cmdstan` gives a ready
`stanc`. Check syntax with `micromamba run -n stan stanc <model>.stan`.

## Headless Chromium (Playwright)

Chromium fails to start with a missing `libnspr4`. Set
`LD_LIBRARY_PATH=<test rig>/env/lib` for the command.
