# Dorado

Dorado converts Oxford Nanopore signal data into sequence reads and can align and summarize those reads.

Dorado is developed by the [Dorado project](https://github.com/nanoporetech/dorado). [TAFFISH](https://taffish.com) maintains this package and its container images.

> If you find TAFFISH useful in your research, please [cite our paper](https://doi.org/10.1093/bioinformatics/btag825).

**TAFFISH Tool** · `dorado` · `2.2.0-r1`

📖 **Documentation** — Find installation instructions and package help on [TAFFISH Hub](https://taffish.github.io/en/apps/dorado/2.2.0-r1/).\
📦 **Container images** — Available on [Docker Hub](https://hub.docker.com/r/taffish/dorado) and [GHCR](https://github.com/taffish/dorado/pkgs/container/dorado).

**[Installation](#installation) · [Data and Databases](#data-and-databases) · [Quick Start](#quick-start) · [Usage](#usage) · [Inputs and Outputs](#inputs-and-outputs) · [Technical Details](#technical-details) · [Citation](#license-and-citation)**

## What's Included

**Dorado 2.2.0** provides `dorado` for Oxford Nanopore data on Linux amd64, with optional NVIDIA GPU support. The upstream license limits use to research purposes and Nanopore data.

Models are separate. Select `dorado-download-models` after the TAFFISH launcher to import local archives offline. The `download` subcommand of `dorado` uses the network and leaves TAFFISH model registration to the user.

## Installation

New to TAFFISH? [Install TAFFISH](https://github.com/taffish/taffish-docs/blob/main/en/quick-start.en.md#install-taffish) and prepare a supported container backend first.

Container platforms: `linux/amd64`.

```sh
taf update
taf install dorado 2.2.0-r1
```

## Data and Databases

<details>
<summary>Models and Data</summary>

References, POD5 files, reads and alignments are project inputs. Models are
separately acquired reusable resources. This image embeds only the fixed
catalog: **166 exact members** across simplex, modification, stereo, polish,
variant and correction classes. Select the appropriate exact IDs, not `all`,
speed aliases, globs, `@latest` or data-driven selectors.

The catalog is mechanically generated from verified v2.2.0 `models.cpp` and
cross-checked against this binary's `download --list-yaml`. Each entry records
its exact ID, type, official CDN URL and source-provided archive SHA256.

- Catalog identity: `89b9d64d17e3d577c423faefb365e03914b4a39b23392b4b5a046723bde771e6`.
- Sorted model-name identity: `4aeaa27253cc556bfec309509df6d12124435d9d129d6165775fc108dfae2945`.
- Resource identity is distinct from app release/build provenance. An older
  version root is not automatically upgraded or adopted.

#### Authorized local import

The helper performs **no network acquisition** and does not redistribute model
ZIPs. Official download documentation describes acquisition and directory reuse,
but no separate authoritative model terms were found establishing third-party
automatic acquisition or site sharing. The software license is not asserted to
cover independent model archives. The caller must obtain each ZIP independently
under applicable ONT terms and confirm authorization, including site reuse when
intended. `--confirm-authorized-local-import` records that confirmation; it is
not a license grant.

Personal install (choose Docker, Podman or Apptainer through
`TAFFISH_CONTAINER_BACKEND`):

```sh
MODEL=dna_r10.4.1_e8.2_400bps_hac@v6.1.0
ROOT="$HOME/.local/share/taffish/models/dorado"
mkdir -p "$ROOT/imports"
# Independently obtain the authorized ZIP at "$ROOT/imports/$MODEL.zip".
TAFFISH_DORADO_MODEL_INSTALL_ROOT="$ROOT" \
  taf-dorado dorado-download-models --dry-run --model "$MODEL"
TAFFISH_DORADO_MODEL_INSTALL_ROOT="$ROOT" \
  taf-dorado dorado-download-models --model "$MODEL" \
  --archive-dir /model-install/imports --confirm-authorized-local-import
```

Repeat `--model EXACT_ID` to import multiple chosen members. No selection is
implicit. The writable setup mount is `/model-install`; the default result is
`/model-install/2.2.0`. It must be a real bind/volume supplied by the wrapper,
so omitting the host install root fails instead of creating ephemeral resources.
Dry-run/listing need no writable mount and create no library.

Administrator-once install, **only if applicable ONT terms authorize sharing**:

```sh
MODEL=dna_r10.4.1_e8.2_400bps_hac@v6.1.0
ROOT=/usr/local/share/taffish/models/dorado
sudo install -d -m 0755 -o "$(id -u)" -g "$(id -g)" "$ROOT" "$ROOT/imports"
# Independently place the authorized ZIP at "$ROOT/imports/$MODEL.zip".
TAFFISH_DORADO_MODEL_INSTALL_ROOT="$ROOT" \
  taf-dorado dorado-download-models --model "$MODEL" \
  --archive-dir /model-install/imports --confirm-authorized-local-import
```

The administrator owns writable files; the helper produces directories `0755`
and files `0644`. Ordinary users need no sudo, network, or write access. The
runtime mount is read-only. Docker uses the caller's UID/GID; Podman also uses
keep-id mapping. These identities are resolved on the host, not hard-coded.
Caller ZIP retention is an explicit
administrator decision; the helper does not delete imported source archives.

#### Discovery and use

The first present root wins, in this order:

1. `TAFFISH_DORADO_MODEL_PATH` (explicit prepared version root).
2. `~/.local/share/taffish/models/dorado/2.2.0`.
3. `/usr/local/share/taffish/models/dorado/2.2.0`.
4. `/opt/taffish/models/dorado/2.2.0`.

Valid root symlinks resolve to their physical host path. Broken symlinks, an
invalid explicit root, or a damaged higher-priority root cause an error rather
than silently falling back. Resource mount paths cannot contain whitespace,
comma, colon or glob characters: the backend bind-token syntaxes do not support
them unambiguously here. This restriction does not apply to ordinary quoted
input/output paths.

Before normal analysis, the launcher verifies catalog identity, root/member
metadata, complete file SHA256 inventories, shared modes, and absence of
unfinished transactions. It exposes the root read-only at `/models/dorado`
but never selects a model for the caller:

```sh
taf-dorado dorado basecaller \
  /models/dorado/dna_r10.4.1_e8.2_400bps_hac@v6.1.0 pod5s/ \
  --device cpu > calls.bam
taf-dorado dorado smallvar aligned.bam reference.fa \
  --models-directory /models/dorado --gvcf --output-dir smallvar-out
taf-dorado dorado-download-models --verify-only --model-root /models/dorado
```

`--inventory` displays recorded identities; `--verify-only` audits all file
contents. Full validation also runs on automatic discovery and before adding a
member. It can take time for large libraries. `TAFFISH_DORADO_MODEL_AUTO_MOUNT=0`
disables automatic mounting; it does not enable implicit downloads.

Successful imports write a positive installed-member list in
`TAFFISH_MODEL_MANIFEST.json`, `TAFFISH_MODEL_INVENTORY.tsv`, and
`TAFFISH_MODEL_READY`, plus per-member manifests/ready markers under `.taffish`.
Only selected members need be installed; the whole catalog is never required.

Normal `dorado` analysis disables CDN fallback. Explicit upstream
`dorado download` remains a manual setup command and creates no TAFFISH receipt.
In v2.2.0 it honors `DORADO_MODELS_DIRECTORY`; choose an explicit writable
destination instead of a read-only prepared root. Directly invoking
`/opt/dorado/bin/dorado` bypasses the policy launcher. This is a reproducibility
contract, not a container security boundary.

#### Space, interruption and recovery

The official catalog does not publish archive sizes; dry-run reports `unknown`,
not a fabricated estimate. Default `--min-free-gb 5` reserves a remaining-space
floor. Checks run before import, after a private verified ZIP snapshot, and
before extraction using the ZIP's uncompressed sizes. Peak space includes the
caller ZIP, private snapshot, extraction staging, and old/new payloads during a
forced replacement. Concurrent filesystem use can still exhaust disk space.

Imports are serialized with a non-blocking lock. Only this transaction's
identified staging/replacement is removed on failure. SIGINT/SIGTERM rollback
restores the old member and metadata where possible. A stopped process releases
its lock; the zero-byte lock file is intentionally persistent, not a stale lock
to delete. SIGKILL/power failure cannot guarantee rollback.

`--force` can repair a selected damaged payload **only when root/member metadata
and all other members remain valid**. It does not bless a damaged whole library:

```sh
TAFFISH_DORADO_MODEL_AUTO_MOUNT=0 TAFFISH_DORADO_MODEL_INSTALL_ROOT="$ROOT" \
  taf-dorado dorado-download-models --model "$MODEL" --force \
  --archive-dir /model-install/imports --confirm-authorized-local-import
```

If cleanup fails, the command returns nonzero with retained recovery paths and
invalidates readiness where safely possible. Old staging/backup directories are
never silently removed on retry. Preserve them for administrator inspection.
For damaged root metadata, uncertain interrupted state, or an unsafe symlink,
preserve the complete old root and import authorized original ZIPs into a **new
empty root** under `/model-install` using `--model-root /model-install/NEWROOT`.
Verify it, then explicitly point `TAFFISH_DORADO_MODEL_PATH` at the new host root.
Do not delete ready markers, old backups or locks to bypass validation.

</details>

## Quick Start

Start with an existing Dorado alignment file named `aligned.bam`. Use a fresh `summary.tsv` path for redirection.

```sh
taf-dorado-v2.2.0-r1 dorado summary aligned.bam > summary.tsv
```

Read `summary.tsv` in the working directory for the tabular read summary.

## Usage

```sh
taf-dorado --help
taf-dorado -- --help
taf-dorado dorado basecaller --help
taf-dorado dorado-download-models --help
```

`taf-dorado dorado ...` explicitly selects the upstream executable. The `--`
form passes option-leading arguments to the default executable. This wrapper
compiles a shell command: paths with spaces passed through it need literal
single quotes retained inside the argument. Shell redirections are handled by
your host shell and use ordinary quoting:

```sh
taf-dorado dorado trim "'reads with spaces.fq'" --sequencing-kit SQK-LSK114 \
  --emit-fastq > 'trimmed reads.fq'
taf-dorado dorado aligner "'reference genome.fa'" "'calls with spaces.bam'" > aligned.bam
taf-dorado dorado summary aligned.bam > summary.tsv
taf-dorado dorado demux --kit-name SQK-NBD114-24 --output-dir demux calls.bam
```

Most commands write their primary result to stdout and diagnostics to stderr.
Demultiplexing and variant calling also have output-directory options. Use
`COMMAND --help` for upstream input requirements; container packaging does not
make an arbitrary read/model/reference combination scientifically compatible.

Upstream error-handling boundary: `dorado trim` given a nonexistent input file
prints the missing-file error but can terminate by signal (exit 139 on the
tested Linux x64 runtime), rather than returning an ordinary error code. The
unmodified official binary behaves identically. Depending on the host's core
dump policy, this can also create a large `core.*` file in the working directory.
Check input paths before running; the packaging preserves upstream diagnostics
and the nonzero status, and does not silently delete crash evidence.

### TAFFISH help

```sh
taf-dorado-v2.2.0-r1 --help
```

See [this release on TAFFISH Hub](https://taffish.github.io/en/apps/dorado/2.2.0-r1/) for the original help and, where available, structured guides, parameters and command previews.

## Inputs and Outputs

Most Dorado commands send results to standard output and diagnostics to standard error. The BAM summary example redirects only the tabular results, so the diagnostic messages stay separate from the TSV file.

## Technical Details

Release: [v2.2.0-r1](https://github.com/taffish/dorado/tree/v2.2.0-r1) · [Package manifest](https://github.com/taffish/dorado/blob/a597da51167fb96b18fc6b7f4253ba44aa757434/taffish.toml) · Image: `ghcr.io/taffish/dorado:2.2.0-r1`

<details>
<summary>Package overview</summary>

Oxford Nanopore Dorado for TAFFISH, packaged from the official Linux x64 binary.

- App: `dorado` / `taf-dorado`, version `2.2.0-r1`, kind `tool`.
- Upstream: [Dorado v2.2.0](https://github.com/nanoporetech/dorado/releases/tag/v2.2.0), runtime `2.2.0+645d4e4`.
- Image: `ghcr.io/taffish/dorado:2.2.0-r1`; native platform: `linux/amd64`.
- Packaging license: Apache-2.0; upstream license: ONT Public License v2.0.
- Default command: `dorado`; automatic command mode and standard streams are enabled.

</details>

<details>
<summary>Installation notes and alternatives</summary>

```sh
taf update
taf install dorado
```

</details>

<details>
<summary>Scope and Release Changes</summary>

This image retains the upstream executable and its runtime libraries without
changing scientific algorithms. It includes `basecaller`, `duplex`, `download`,
`aligner`, `summary`, `demux`, `trim`, `correct`, `polish`, `smallvar`, and the
remaining commands shown by upstream help.

Version 2.2.0 adds DNA HAC v6.1 and related modified-base, polish and variant
models, updated RNA modification models, and revised bacterial polish models.
It changes smallvar VCF fields/quality calculations, output normalization and
gVCF handling. Check the upstream release notes before comparing VCF output
with older releases. `download` now respects `DORADO_MODELS_DIRECTORY`.
Bundled upstream dependencies include POD5 0.3.49 and HTSlib 1.24.

The official generic Linux archive is x64. Upstream ARM distributions target
specific NVIDIA Jetson/DGX Spark environments; they are not generic ARM64
substitutes and are not included here. GPU drivers, NVIDIA container runtime
configuration, model bundles, reference genomes and sequencing data are not
included. The package is a CLI, not a GUI/service. MinKNOW is a separate product;
no desktop, browser or noVNC service is added by this app.

**License change:** Dorado 2.2.0 uses ONT Public License v2.0. Its grant is limited
to the defined **Research Purposes** and **Nanopore Data**. Review the complete
[upstream license](https://github.com/nanoporetech/dorado/blob/v2.2.0/LICENCE.txt)
before use or redistribution. It is not a general permissive software license.

</details>

<details>
<summary>Backends and Optional GPU</summary>

Docker and Podman automatically receive app-intrinsic `--platform linux/amd64`;
do not repeat it in user runtime arguments. Compatible ARM hosts may use their
engine's amd64 emulation, with its performance and device limitations. Native
Linux x64 is the declared platform.

An explicit prepared root works with each backend:

```sh
TAFFISH_DORADO_MODEL_PATH=/abs/models/2.2.0 \
  TAFFISH_CONTAINER_BACKEND=docker taf-dorado dorado --version
TAFFISH_DORADO_MODEL_PATH=/abs/models/2.2.0 \
  TAFFISH_CONTAINER_BACKEND=podman taf-dorado dorado --version
TAFFISH_DORADO_MODEL_PATH=/abs/models/2.2.0 \
  TAFFISH_CONTAINER_BACKEND=apptainer taf-dorado dorado --version
```

Apptainer uses the same read-only root contract. For explicit diagnostic binds:

```sh
TAFFISH_DORADO_MODEL_AUTO_MOUNT=0 \
  TAFFISH_APPTAINER_RUN_ARGS="--bind /abs/models/2.2.0:/models/dorado:ro" \
  TAFFISH_CONTAINER_BACKEND=apptainer taf-dorado dorado --version
```

NVIDIA GPU access requires compatible hardware, drivers and site configuration.
These optional runtime switches are not proof of GPU validation:

```sh
TAFFISH_DOCKER_RUN_ARGS="--gpus all" TAFFISH_CONTAINER_BACKEND=docker \
  taf-dorado dorado basecaller /models/dorado/MODEL pod5s/ --device cuda:all > calls.bam
TAFFISH_PODMAN_RUN_ARGS="--device nvidia.com/gpu=all" TAFFISH_CONTAINER_BACKEND=podman \
  taf-dorado dorado basecaller /models/dorado/MODEL pod5s/ --device cuda:all > calls.bam
TAFFISH_APPTAINER_RUN_ARGS="--nv" TAFFISH_CONTAINER_BACKEND=apptainer \
  taf-dorado dorado basecaller /models/dorado/MODEL pod5s/ --device cuda:all > calls.bam
```

`--device cpu` needs no GPU mapping, but model-dependent commands still require
compatible authorized resources. No production-model or GPU scientific
validation is claimed by the lightweight packaging acceptance tests.

</details>

<details>
<summary>Container Contents and Provenance</summary>

- `/usr/local/bin/dorado`: validation/policy launcher.
- `/opt/dorado/bin/dorado`: official executable, stripped of unneeded ELF symbols.
- `/opt/dorado/lib`: bundled libtorch, CUDA, cuDNN and other runtime libraries.
- `/usr/local/bin/dorado-download-models`: offline selected-member resource helper.
- `/opt/dorado/share/dorado/model-catalog.json`: fixed source/runtime catalog.
- `/opt/dorado/share/doc/dorado/source.txt`: source locations and identities.
- `/opt/dorado/share/licenses/dorado/`: complete ONT license, intervaltree notice,
  upstream `--licences` inventory and resource boundary notice.
- `/opt/dorado/share/testdata/dorado-smoke.sh`: offline packaging regression suite.
- `curl`: upstream explicit downloader's fallback dependency, not helper acquisition.

Official binary archive: `3,473,625,059` bytes; SHA256
`c2376701a48bc6227a9cb5ad1d0b9ada60b5f3c8760a657066131fdf0d9545c4`.
The release metadata does not provide a binary checksum; this value is recorded
from the exact official download. Official source archive SHA256:
`47e711c084ffde02c41c363668af01e4af4a2474660fdbd3b6f27838f7c1e5b5`;
tag commit: `645d4e4fa64d8e964f1663a22cacd0b934281178`.

The Dockerfile uses a fixed base digest, verifies source/archive/license bytes,
removes static/bytecode caches, strips unneeded symbols and fixes cuDNN symlinks.
It retains the CUDA/libtorch payloads needed by the official feature surface.
The image does not relicense vendor components. Live Debian package indexes and
upstream hosting can drift; the Dockerfile explains these rebuild boundaries.
Checksum mismatches must not be bypassed or silently replaced.

</details>

<details>
<summary>Validation Boundary</summary>

Native Linux amd64 acceptance passed on Docker, rootless Podman and Apptainer
using a SIF exported from the same candidate image. Each manifest command ran
independently offline; Docker and Podman also passed the full non-root,
read-only-root matrix. Final generated wrappers passed help/command/pipe,
quoted-path, real resource-bind, interruption, recovery and idempotence checks.
Docker and Podman additionally verified a distinct reader UID against a
read-only library owned by another UID.

The uncompressed amd64 image is **5,721,293,836 bytes** (about 5.33 GiB). Most of
it is the official CUDA, cuDNN and libtorch runtime, retained for the upstream
feature surface. All 32 retained ELF files have unchanged loadable segments
and program headers compared with the official archive; only stripped
section-table metadata is normalized for this comparison.

Tests exercise help, exact version/catalog, licenses, offline trim/alignment,
ordinary UID/read-only operation and synthetic resource transactions. Resource
fixtures validate the helper/launcher contract, not production model weights.
No large POD5 run, scientific accuracy, GPU inference, model-dependent
basecalling/polishing/variant-calling result, or model redistribution right is
claimed. There is no GUI/report surface to validate for this CLI package.

</details>

## License and Citation

TAFFISH packaging: `Apache-2.0`.

Upstream license information: Oxford Nanopore Technologies PLC Public License v2.0.

TAFFISH packaging is Apache-2.0. Dorado, its models and bundled vendor libraries
retain their applicable upstream terms; the packaging license does not override
them. See the complete ONT v2.0 license linked above and the in-image notices.

Suggested upstream repository citation:

> Oxford Nanopore Technologies. Dorado: Oxford Nanopore's basecaller.
> https://github.com/nanoporetech/dorado

[Official documentation](https://software-docs.nanoporetech.com/dorado/latest/)
and [upstream source](https://github.com/nanoporetech/dorado).

### Citing TAFFISH

Han K et al. [TAFFISH: shell-native command-level reproducibility for bioinformatics](https://doi.org/10.1093/bioinformatics/btag825). *Bioinformatics*. 2026;42(12):btag825.
