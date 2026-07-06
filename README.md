# dorado

`dorado` packages Oxford Nanopore Dorado for TAFFISH.

Package identity:

- name: `dorado`
- command: `taf-dorado`
- kind: `tool`
- TAFFISH version: `2.0.1-r1`
- TAFFISH app license: Apache-2.0
- upstream release: `nanoporetech/dorado` `v2.0.1`
- runtime version: `2.0.1+bf630305`
- container image: `ghcr.io/taffish/dorado:2.0.1-r1`
- native platform: `linux/amd64`
- default upstream command: `dorado`

## What This App Packages

This app packages Dorado v2.0.1 from the official Oxford Nanopore
`dorado-2.0.1-linux-x64.tar.gz` binary archive. Dorado is a high-performance
analysis engine for Oxford Nanopore reads, including basecalling and related
read-processing commands.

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
auditable.

## Platform and GPU Notes

The packaged image is native `linux/amd64`. `src/main.taf` asks Docker and
Podman to run the image as `linux/amd64`, so Apple Silicon and other arm64 hosts
use amd64 emulation when supported by the backend. This is not native Jetson or
generic linux-arm64 support.

Dorado is optimized for NVIDIA GPUs. GPU use is optional from the TAFFISH app
perspective because CPU mode and non-basecalling commands can run without GPU
device mounts. To use GPUs, configure the host backend and pass the appropriate
runtime option, for example `TAFFISH_DOCKER_RUN_ARGS="--gpus all"` for Docker.

## Container Contents

- `/opt/dorado/bin/dorado`: upstream Dorado executable.
- `/opt/dorado/lib`: upstream runtime libraries bundled by the official archive.
- `/opt/dorado/share/doc/dorado/source.txt`: TAFFISH packaging source note.
- `/opt/dorado/share/licenses/dorado/`: upstream license notice when present in
  the official archive.
- `/opt/dorado/share/testdata/dorado-smoke.sh`: TAFFISH smoke helper.

The Dockerfile preserves the official runtime layout, removes obvious
non-runtime cache artifacts such as static archives and Python bytecode,
strips unneeded ELF symbols, and normalizes bundled cuDNN symlinks to remain
self-contained under `/opt/dorado`. It does not prune CUDA/libtorch runtime
payloads because those are part of Dorado's supported Linux x64 feature
surface.

## Smoke Coverage

The smoke checks cover:

- `dorado` executable existence.
- runtime version `2.0.1+bf630305`.
- top-level help and key subcommand help.
- model downloader help without downloading any model.
- a tiny offline `dorado trim --sequencing-kit ... --emit-fastq` path on a synthetic FASTQ file.
- a tiny offline `dorado aligner` FASTA/FASTQ path.
- dynamic-library resolution for the main Dorado executable during image build.

Smoke deliberately does not download production models, run GPU basecalling, run
large POD5 datasets, call variants, polish assemblies, or validate scientific
accuracy on real sequencing data.

## License and Citation

TAFFISH app packaging is Apache-2.0.

Upstream Dorado is distributed under the Oxford Nanopore Technologies PLC Public
License, v1.0. The official upstream repository is:

<https://github.com/nanoporetech/dorado>

Detailed Dorado documentation is available at:

<https://software-docs.nanoporetech.com/dorado/latest/>
