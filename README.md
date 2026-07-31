# dorado

`dorado` packages Oxford Nanopore Dorado for TAFFISH.

Package identity:

- name: `dorado`
- command: `taf-dorado`
- kind: `tool`
- TAFFISH version: `2.1.1-r1`
- TAFFISH app license: Apache-2.0
- upstream release: `nanoporetech/dorado` `v2.1.1`
- runtime version: `2.1.1+d66c17c`
- container image: `ghcr.io/taffish/dorado:2.1.1-r1`
- native platform: `linux/amd64`
- default upstream command: `dorado`

## What This App Packages

This app packages Dorado v2.1.1 from the official Oxford Nanopore
`dorado-2.1.1-linux-x64.tar.gz` binary archive. Dorado is a high-performance
analysis engine for Oxford Nanopore reads, including basecalling and related
read-processing commands.

Upstream 2.1.1 is a bug-fix release after 2.1.0. It fixes minor
non-determinism when v5.0.0-or-newer SUP models use variable chunk-size
optimisation, and fixes a `smallvar` edge case that could emit variants with
missing ALT alleles and incorrect genotypes. It does not add or remove public
commands or change the upstream platform distributions. The source delta also
updates the internal Koi implementation from 0.7.3 to 0.7.4 as part of these
basecalling fixes; it remains embedded in the official Dorado distribution.

The TAFFISH wrapper is intentionally thin:

```sh
taf-dorado -- --help
taf-dorado dorado --help
taf-dorado dorado basecaller --help
```

Because this is a normal tool app, automatic command mode is available. A
non-option-leading command such as `taf-dorado dorado ...` runs that executable
inside the same container. Option-leading arguments such as upstream `--help`
can be passed to the default `dorado` command with `taf-dorado -- --help`.

## Scope

This app supports the Dorado command surface provided by the official linux-x64
archive, including:

- `dorado basecaller`
- `dorado duplex`
- `dorado download`
- `dorado aligner`
- `dorado summary`
- `dorado demux`
- `dorado trim`
- `dorado correct`
- `dorado polish`
- `dorado smallvar`
- other subcommands shown by `dorado --help`

This app does not package production Dorado model bundles, reference genomes,
example POD5 datasets, GPU drivers, NVIDIA container runtime setup, Jetson
linux-arm64 binaries, macOS Metal support, or Windows builds.

## Usage

Show wrapper and upstream help:

```sh
taf-dorado --help
taf-dorado -- --help
taf-dorado dorado basecaller --help
```

Download a model explicitly:

```sh
taf-dorado dorado download \
  --model dna_r10.4.1_e8.2_400bps_hac@v5.2.0 \
  --directory dorado-models
```

Run CPU basecalling with an explicit local model path:

```sh
taf-dorado dorado basecaller \
  dorado-models/dna_r10.4.1_e8.2_400bps_hac@v5.2.0 \
  pod5s/ \
  --device cpu \
  > calls.bam
```

Run GPU basecalling on a Docker host with NVIDIA container runtime configured:

```sh
TAFFISH_CONTAINER_BACKEND=docker \
TAFFISH_DOCKER_RUN_ARGS="--gpus all" \
taf-dorado dorado basecaller hac pod5s/ --device cuda:all > calls.bam
```

Run common non-basecalling commands:

```sh
taf-dorado dorado aligner ref.fa calls.bam > aligned.bam
taf-dorado dorado summary calls.bam > summary.tsv
taf-dorado dorado demux --kit-name SQK-NBD114-24 --output-dir demux calls.bam
taf-dorado dorado trim reads.fastq --sequencing-kit SQK-LSK114 --emit-fastq > trimmed.fastq
```

Run `smallvar` with the new gVCF output mode:

```sh
taf-dorado dorado smallvar \
  aligned.bam \
  reference.fa \
  --models-directory dorado-models \
  --gvcf \
  --output-dir smallvar-out
```

The Dorado 2.1 series also provides `--hemizygous-regions` for regions where
haploid calls are expected. `smallvar` still requires compatible
Dorado-aligned data and a compatible model; this app does not hide those
scientific input requirements.

## Models and Data

Models are intentionally not baked into the image. Dorado can automatically
download models when network access is available, but reproducible TAFFISH runs
should prefer explicit model management:

1. Download models into a project or shared model directory with
   `dorado download`.
2. Reuse the downloaded model path in `dorado basecaller`, `dorado duplex`,
   `dorado polish`, or variant-calling commands.
3. Keep the model directory visible to the selected container backend.

This avoids hiding a network download inside a flow and makes model versions
auditable. Dorado first uses its built-in download paths and can fall back to
an external `curl` command; this image includes `curl` so that upstream fallback
remains available.

## Platform and GPU Notes

The packaged image is native `linux/amd64`. `src/main.taf` asks Docker and
Podman to run the image as `linux/amd64`, so Apple Silicon and other arm64 hosts
use amd64 emulation when supported by the backend. This is not native Jetson or
generic linux-arm64 support. Upstream also publishes separate Linux arm64
archives for Jetson Orin and for Jetson Thor/DGX Spark. Those distributions
have hardware- and CUDA-specific support boundaries and are not treated as a
generic arm64 image by this app.

Dorado is optimized for NVIDIA GPUs. GPU use is optional from the TAFFISH app
perspective because CPU mode and non-basecalling commands can run without GPU
device mounts. To use GPUs, configure the host backend and pass the appropriate
runtime option, for example `TAFFISH_DOCKER_RUN_ARGS="--gpus all"` for Docker.

## Container Contents

- `/opt/dorado/bin/dorado`: upstream Dorado executable.
- `/opt/dorado/lib`: upstream runtime libraries bundled by the official archive.
- `/usr/bin/curl`: fallback downloader invoked by Dorado when built-in model
  download paths fail.
- `/opt/dorado/share/doc/dorado/source.txt`: TAFFISH packaging source note.
- `/opt/dorado/share/licenses/dorado/`: complete ONT license fetched from the
  exact source commit, the TAFFISH source notice, and retained
  intervaltree/kadayashi-klib license notices.
- `/opt/dorado/share/testdata/dorado-smoke.sh`: TAFFISH smoke helper.

The official archive is `3,466,618,042` bytes. Upstream does not publish a
stable SHA256 value in the GitHub release metadata; TAFFISH therefore records
and verifies SHA256
`531f54e75cff0fde4ff73cf9600d28eb656de0ff235dca9e7a93656acdfc7409`
from the exact official download. The Dockerfile also records the source tag
URL and tag commit `d66c17c657a55eaa2a6e3b5551cc83fd0a4a28b5`. The image
carries the upstream license and a source-location notice.

The official archive bundles libtorch, CUDA, cuDNN, and related runtime
components. TAFFISH preserves these files for Dorado's supported CPU/GPU
feature surface and does not relicense them; their applicable vendor terms
remain separate from both the TAFFISH Apache-2.0 packaging license and the ONT
license for Dorado itself.

The Dockerfile preserves the official runtime layout, removes obvious
non-runtime cache artifacts such as static archives and Python bytecode,
strips unneeded ELF symbols, and normalizes bundled cuDNN symlinks to remain
self-contained under `/opt/dorado`. It does not prune CUDA/libtorch runtime
payloads because those are part of Dorado's supported Linux x64 feature
surface.

## Smoke Coverage

The smoke checks cover:

- `dorado` executable existence.
- runtime version `2.1.1+d66c17c`.
- complete ONT license presence and its stable Research Purposes marker.
- top-level help and key subcommand help.
- Dorado 2.1-series `smallvar --gvcf` and `--hemizygous-regions` option surfaces.
- the external `curl` executable used by Dorado's model-download fallback.
- model downloader help without downloading any model.
- a tiny offline `dorado trim --sequencing-kit ... --emit-fastq` path on a synthetic FASTQ file.
- a tiny offline `dorado aligner` FASTA/FASTQ path.
- dynamic-library resolution for the main Dorado executable during image build.

Smoke deliberately does not download production models, run GPU basecalling, run
large POD5 datasets, call variants, polish assemblies, or validate scientific
accuracy on real sequencing data. The 2.1.1 SUP determinism and `smallvar`
correctness fixes require compatible production models and dedicated datasets,
so their scientific regressions remain upstream-validated rather than being
recreated by this lightweight offline smoke.

## License and Citation

TAFFISH app packaging is Apache-2.0.

Upstream Dorado is distributed under the Oxford Nanopore Technologies PLC Public
License, v1.0. Its grant is limited to the license-defined `Research Purposes`;
it is not a general permissive software license. Users and redistributors
should review the complete upstream terms before use or distribution. The
official upstream repository is:

<https://github.com/nanoporetech/dorado>

Detailed Dorado documentation is available at:

<https://software-docs.nanoporetech.com/dorado/latest/>
