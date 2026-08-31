# dorado

`dorado` packages Oxford Nanopore Dorado for TAFFISH.

Package identity:

- name: `dorado`
- command: `taf-dorado`
- kind: `tool`
- TAFFISH version: `2.1.2-r2`
- TAFFISH app license: Apache-2.0
- upstream release: `nanoporetech/dorado` `v2.1.2`
- runtime version: `2.1.2+8b8fc5d`
- container image: `ghcr.io/taffish/dorado:2.1.2-r2`
- native platform: `linux/amd64`
- default upstream command: `dorado`

## Installation

```sh
taf update
taf install dorado
```

## What This App Packages

This app packages Dorado v2.1.2 from the official Oxford Nanopore
`dorado-2.1.2-linux-x64.tar.gz` binary archive. Dorado is a high-performance
analysis engine for Oxford Nanopore reads, including basecalling and related
read-processing commands.

Upstream 2.1.2 is a bug-fix release after 2.1.1. It fixes the `summary`
`barcode_arrangement` column being reported as `unclassified`, and fixes
non-determinism with the v6.0.0 HAC model. It does not add or remove public
commands or change the upstream platform distributions.

TAFFISH release r2 is a same-upstream backend repair. It moves the synthetic
`model-policy` direct-smoke root from the production mount target `/models` to
the command's unique `/tmp` tree, so the exact policy launcher can be tested on
a read-only SIF without weakening the production `/models/dorado` contract.

The TAFFISH wrapper keeps command dispatch thin while adding only the model
resource policy required for reproducible runs:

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

The official archive and source tree expose a command-line application rather
than an optional local GUI package, GUI extra, desktop entry point, or browser
front end. MinKNOW is a separate Oxford Nanopore product rather than a GUI extra
or companion executable shipped by this Dorado package, so GUI/noVNC packaging
is not applicable to this app.

## Usage

Show wrapper and upstream help:

```sh
taf-dorado --help
taf-dorado -- --help
taf-dorado dorado basecaller --help
```

The TAFFISH helper never downloads a model. First obtain the exact
`<MODEL>.zip` independently through an ONT route and terms that authorize your
use, then place it in an import directory outside the version root. Import one
exact member into the personal standard root:

```sh
MODEL=dna_r10.4.1_e8.2_400bps_hac@v6.0.0
ROOT="$HOME/.local/share/taffish/models/dorado"
mkdir -p "$ROOT/imports"
# Independently place the authorized $MODEL.zip at $ROOT/imports/$MODEL.zip.
TAFFISH_DORADO_MODEL_INSTALL_ROOT="$ROOT" \
taf-dorado dorado-download-models --dry-run --model "$MODEL"
TAFFISH_DORADO_MODEL_INSTALL_ROOT="$ROOT" \
taf-dorado dorado-download-models \
  --archive-dir /model-install/imports \
  --model "$MODEL" \
  --confirm-authorized-local-import
```

`TAFFISH_DORADO_MODEL_INSTALL_ROOT` is an app-intrinsic read-write setup mount
for Docker, Podman and Apptainer. Choose a backend with
`TAFFISH_CONTAINER_BACKEND=docker`, `podman`, or `apptainer`; the archive placed
under the host install parent's `imports/` directory appears at the stable
container path `/model-install/imports`, so no additional archive mount is
needed. Docker, Podman and Apptainer setup/read-only mount behavior is
runtime-tested; the Apptainer evidence used the actual candidate SIF under an
ordinary UID/GID 1000 payload in an isolated Linux VM.

If an incomplete or damaged higher-priority root already exists, normal
auto-discovery intentionally fails before the resource import command starts.
Repair that same root with auto-mount disabled only for the repair invocation:

```sh
TAFFISH_DORADO_MODEL_AUTO_MOUNT=0 \
TAFFISH_DORADO_MODEL_INSTALL_ROOT="$ROOT" \
taf-dorado dorado-download-models --model "$MODEL" --force \
  --archive-dir /model-install/imports \
  --confirm-authorized-local-import
```

After the successful atomic replacement, omit
`TAFFISH_DORADO_MODEL_AUTO_MOUNT=0`; ordinary analysis again discovers and
validates the repaired version root.

The completed `2.1.2` root is discovered and mounted read-only at
`/models/dorado`. Run CPU basecalling with the exact prepared member path:

```sh
taf-dorado dorado basecaller \
  /models/dorado/dna_r10.4.1_e8.2_400bps_hac@v6.0.0 \
  pod5s/ \
  --device cpu \
  > calls.bam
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
  --models-directory /models/dorado \
  --gvcf \
  --output-dir smallvar-out
```

The Dorado 2.1 series also provides `--hemizygous-regions` for regions where
haploid calls are expected. `smallvar` still requires compatible
Dorado-aligned data and a compatible model; this app does not hide those
scientific input requirements.

## Models and Data

Production resources are split deliberately. Reference genomes, POD5
inputs, reads, and alignments are project-specific inputs. Dorado neural-network
models are reusable, named and versioned resources. Dorado 2.1.2 exposes 153
exact members across simplex, modification, stereo, polish, variant and
correction classes. Each member is a fixed reusable unit; the user explicitly
chooses the members appropriate to the chemistry and analysis, and the command
imports only that exact set for repeated personal use or, where the applicable
ONT terms independently authorize it, internal site reuse. Models are not baked
into this already large runtime image.

The image carries a catalog mechanically generated from the exact v2.1.2
`models.cpp` archive checksums and cross-checked against this runtime's
`dorado download --list-yaml` model-name set. The source archive is actually
downloaded and verified during the canonical build. Catalog members record
exact IDs, types, official ONT CDN URLs and archive SHA256 values. Dorado 2.1.2
does not publish expected archive sizes in that catalog, so `--dry-run` reports
`unknown`. The fixed catalog identity is
`823110c79555352cd3dbebcae2cc4ff0c3b82c44442f4d861493266a6e00e796`, and
the sorted model-name-set identity is
`25033e36fbfdeba21d138ff19e60baf36edfb0d9647cb54450753824af368971`.
These resource identities are distinct from app release `2.1.2-r2` and from
each member archive SHA256. The default `--min-free-gb 5` is a remaining-space
floor on the persistent install filesystem before import and after the private
verified archive snapshot; it is not a model-size estimate or a guarantee that
a large import will fit. Peak space must also accommodate the caller-supplied
ZIP, the private verified ZIP snapshot, same-filesystem extraction staging and,
during `--force`, both the old and new member until atomic promotion completes.

`dorado-download-models` requires one or more repeatable exact `--model` values.
It rejects no selector, `all`, speed aliases, globs, `@latest`, data-driven
selection, duplicates and unknown IDs. It has no HTTP client or automatic
download path: `--archive-dir` must contain caller-supplied `<MODEL>.zip` files.
The command verifies the catalog SHA256, uses an exclusive install lock,
same-filesystem staging, safe ZIP extraction, per-file SHA256 inventory, exact
`0755`/`0644` shared modes and atomic member promotion.
Existing members are skipped only after full manifest and file verification;
empty directories and damaged partial roots fail closed. Use `--force` only for
an intentional verified replacement and `--verify-only` for a deep audit. ZIP
retention/removal remains an explicit caller or administrator decision.

If strict transaction cleanup fails, the current command removes the root ready
marker and returns nonzero. When transaction data remains, the error reports
its exact path and later installs are blocked until an administrator inspects
any retained backup, recovers it if needed, and removes only the listed path.
If no transaction path remains, a later fully verified repair may rebuild
readiness. This prevents `--force` from hiding orphaned old models or snapshots.

A real install is accepted only when the host sets
`TAFFISH_DORADO_MODEL_INSTALL_ROOT`; the wrapper then creates a persistent
read-write `/model-install` bind and an internal mount marker. Omitting that host
setting fails before archive access, so a successful message can never
refer to an ephemeral container filesystem. `--dry-run` and catalog listing do
not require an install mount.

Versioned roots and discovery priority are:

1. `TAFFISH_DORADO_MODEL_PATH` (an explicit prepared `2.1.2` root).
2. `~/.local/share/taffish/models/dorado/2.1.2`.
3. `/usr/local/share/taffish/models/dorado/2.1.2`.
4. `/opt/taffish/models/dorado/2.1.2`.

`TAFFISH_DORADO_MODEL_INSTALL_ROOT` names the writable parent used only while
running the resource command; it is mounted at `/model-install`, and it defaults
to `/model-install/2.1.2`. A prepared root is accepted only when its root
manifest, positive member inventory, root ready marker, per-member manifests
and member directories agree. It is then mounted read-only at `/models/dorado`
for Docker, Podman or Apptainer. Symlinks are resolved to their physical host
path. `TAFFISH_DORADO_MODEL_AUTO_MOUNT=0` disables discovery. An invalid
explicit or higher-priority root causes the backend command to fail instead of
silently switching roots. Auto-mount exposes the validated partial root but
does not select a model; pass `/models/dorado/<exact-model-id>` explicitly.
Physical host paths containing whitespace, comma, colon, or shell glob characters
are rejected because Docker/Podman mount tokens and Apptainer's
comma-separated bind syntax cannot preserve them unambiguously across backends.

For a site install, create `/usr/local/share/taffish/models/dorado` or
`/opt/taffish/models/dorado` only after the organization has confirmed that its
applicable ONT terms authorize the intended internal sharing. Grant one
administrator write access, place independently obtained archives in the
parent's `imports/` directory, and run the same command through
`TAFFISH_DORADO_MODEL_INSTALL_ROOT`. After import, remove group/other write
access. Ordinary users then reuse the validated version root without sudo,
network or write access; the runtime bind is also read-only. The import command validates
exact directory/file modes but deliberately does not hard-code a host UID/GID,
which differs across rootful, rootless and Apptainer sites.

Normal analysis is fail-closed for implicit model downloads: before dispatch,
the packaged `dorado` launcher validates the prepared root against the exact
catalog, root/member schemas and hashes, inventory, identities, and actual file
layout/sizes, then disables CDN fallback. Reproducible runs should use prepared
exact paths and can run with container networking disabled. The normal
`/usr/local/bin/dorado` launcher exposes no analysis-time opt-out. This is a
reproducibility policy, not a container security boundary: deliberately invoking
`/opt/dorado/bin/dorado` through automatic command mode or a shell bypasses the
launcher and produces no prepared-root validation or TAFFISH reproducibility
receipt. The explicit upstream `dorado download` setup command remains available
for manual compatibility, but it does not create TAFFISH inventory metadata;
prepared-root discovery therefore excludes that output.
Run
`taf-dorado dorado-download-models --verify-only --model-root /models/dorado`
for the deeper per-file SHA256 audit.

Official Dorado documentation describes CDN download and reuse from a model
directory, but no authoritative separate terms were found that establish model
ZIP rights for a third-party automatic downloader or administrator-once site
sharing. The Dorado software license is not silently asserted to cover those
independent archives. Therefore the TAFFISH helper performs no acquisition and
requires `--confirm-authorized-local-import` for caller-supplied ZIPs. This flag
records the caller's confirmation; it is not a license grant. TAFFISH embeds or
redistributes no model archive and claims no redistribution right. If the
applicable ONT terms do not authorize site reuse, use a personal root instead.

Offline smoke validates exact selection, local ZIP checksum verification,
transaction rollback, control-path safety, permissions and prepared-root
behavior with synthetic fixtures. It does not prove authorization for any
production archive and does not validate model-dependent basecalling; those
remain separate license and scientific gates.

## Backend Usage and Capability Matrix

The image is native `linux/amd64`. The app itself records
`--platform linux/amd64` for Docker and Podman, so the ordinary wrapper command
automatically uses amd64 emulation on an arm64 host. Users should not repeat
that app-intrinsic argument in `TAFFISH_*_RUN_ARGS`.

| Capability | Docker | Podman | Apptainer | Validation and boundary |
| --- | --- | --- | --- | --- |
| CPU and backend-neutral CLI | Available; wrapper selects `linux/amd64` | Available; wrapper selects `linux/amd64` | Available from the actual read-only amd64 SIF on a compatible amd64 runtime | Docker/Podman wrappers and the Apptainer 1.5.3 SIF passed exact help, trim, aligner and policy smoke; model-dependent CPU basecalling was not validated |
| NVIDIA GPU | Optional `--gpus all`; command below | Optional CDI device; command below | Optional `--nv`; command below | Syntax is documented, but no GPU path was runtime-validated because no NVIDIA host was available |
| Prepared read-only model root | Automatic `--volume` from a standard/override root | Automatic `--volume` from the same contract | Automatic `--bind` from the same contract | All three canonical wrapper contracts passed explicit root, automatic discovery, disable, fail-closed and writable install-bind checks; the fixture is synthetic, not a production model |
| arm64 host | amd64 emulation | amd64 emulation | No native arm64 payload; controlled amd64 emulation was used only for packaging QA | A production Apptainer site should use native linux/amd64 unless its administrator has configured cross-architecture emulation; Jetson archives are not generic arm64 substitutes |

Dorado is optimized for NVIDIA GPUs, but CPU mode and non-basecalling commands
do not require a device mount. GPU access is optional machine/site policy, so it
is supplied through the selected backend's runtime-argument variable. Use an
explicit local model path so a production command does not hide a download:

Docker (not GPU-runtime-validated):

```sh
TAFFISH_DOCKER_RUN_ARGS="--gpus all" \
TAFFISH_CONTAINER_BACKEND=docker \
taf-dorado dorado basecaller \
  /models/dorado/dna_r10.4.1_e8.2_400bps_hac@v6.0.0 \
  pod5s/ --device cuda:all > calls.bam
```

Podman with NVIDIA CDI configured (not GPU-runtime-validated):

```sh
TAFFISH_PODMAN_RUN_ARGS="--device nvidia.com/gpu=all" \
TAFFISH_CONTAINER_BACKEND=podman \
taf-dorado dorado basecaller \
  /models/dorado/dna_r10.4.1_e8.2_400bps_hac@v6.0.0 \
  pod5s/ --device cuda:all > calls.bam
```

Apptainer on a native `linux/amd64` NVIDIA host (the backend and model binds
were runtime-validated; the GPU path was not):

```sh
TAFFISH_APPTAINER_RUN_ARGS="--nv" \
TAFFISH_CONTAINER_BACKEND=apptainer \
taf-dorado dorado basecaller \
  /models/dorado/dna_r10.4.1_e8.2_400bps_hac@v6.0.0 \
  pod5s/ --device cuda:all > calls.bam
```

For an explicit prepared root outside the standard locations, set one typed
override and use the container path explicitly. Replace `/abs/models/2.1.2` and
`MODEL` below:

```sh
TAFFISH_DORADO_MODEL_PATH=/abs/models/2.1.2 \
TAFFISH_CONTAINER_BACKEND=docker \
taf-dorado dorado basecaller \
  /models/dorado/MODEL pod5s/ --device cpu > calls.bam

TAFFISH_DORADO_MODEL_PATH=/abs/models/2.1.2 \
TAFFISH_CONTAINER_BACKEND=podman \
taf-dorado dorado basecaller \
  /models/dorado/MODEL pod5s/ --device cpu > calls.bam

TAFFISH_DORADO_MODEL_PATH=/abs/models/2.1.2 \
TAFFISH_CONTAINER_BACKEND=apptainer \
taf-dorado dorado basecaller \
  /models/dorado/MODEL pod5s/ --device cpu > calls.bam
```

The canonical Apptainer bind contract passed on the actual candidate SIF. If
automatic discovery must be bypassed while diagnosing a host path, the
copyable manual fallback is:

```sh
TAFFISH_DORADO_MODEL_AUTO_MOUNT=0 \
TAFFISH_APPTAINER_RUN_ARGS="--bind /abs/models/2.1.2:/models/dorado:ro" \
TAFFISH_CONTAINER_BACKEND=apptainer \
taf-dorado dorado --version
```

It must point to a verified prepared root. On arm64, use Docker/Podman amd64
emulation or a native `linux/amd64` host; this app does not claim native arm64
or Jetson support.

## Container Contents

- `/usr/local/bin/dorado`: policy launcher; explicit `download` remains
  available while analysis-time implicit downloads are disabled by default.
- `/opt/dorado/bin/dorado`: unwrapped upstream executable used internally by
  the policy launcher; its unneeded ELF symbols are stripped during packaging,
  and no unguarded convenience alias is exposed.
- `/opt/dorado/lib`: upstream runtime libraries bundled by the official archive.
- `/usr/local/bin/dorado-download-models`: selected-member, local-archive import
  and prepared-root transaction command; it contains no network downloader.
- `/opt/dorado/share/dorado/model-catalog.json`: exact 2.1.2 model catalog and
  source-derived archive SHA256 values.
- `/usr/bin/curl`: fallback downloader invoked by Dorado when built-in model
  download paths fail.
- `/opt/dorado/share/doc/dorado/source.txt`: TAFFISH packaging source note.
- `/opt/dorado/share/licenses/dorado/`: complete ONT license fetched from the
  exact source commit, the TAFFISH source notice, and retained
  intervaltree/kadayashi-klib license notices.
- `/opt/dorado/share/testdata/dorado-smoke.sh`: TAFFISH smoke script.

The official archive is `3,466,666,099` bytes. Upstream does not publish a
stable SHA256 value in the GitHub release metadata; TAFFISH therefore records
and verifies SHA256
`f4ed83acfb75cf07ffe8a0fc78e26828fc911fcfc8177920be6104e1d0e02485`
from the exact official download. The Dockerfile also records the source tag
URL and tag commit `8b8fc5d36a9c0baab262a743cb175b5878e38ca6`. The image
carries the upstream license and a source-location notice. An independent
download of the `v2.1.2` source archive produced SHA256
`a434a5685a8324a29911412280869bb1f035d8fe8140368f592e2b55efdc1570`.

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
- runtime version `2.1.2+8b8fc5d`.
- complete ONT license presence and its stable Research Purposes marker.
- the embedded third-party licence inventory, including htslib and minimap2.
- top-level help and key subcommand help.
- Dorado 2.1-series `smallvar --gvcf` and `--hemizygous-regions` option surfaces.
- the external `curl` executable used by Dorado's model-download fallback.
- local-import helper help and the structured embedded model catalog without
  downloading any model.
- exact-selector resource contract, dry-run identities, authorization boundary,
  mandatory local archives, and rejection of implicit
  `all`/alias/unknown/duplicate selectors.
- synthetic offline resource transactions covering local ZIP checksum, lock,
  private immutable snapshot behavior under path-swap and same-inode rewrite,
  safe extraction, strict transaction cleanup, atomic rollback, positive
  partial-root inventory, idempotency, corruption rejection and exact shared
  file permissions.
- refusal to install into an unmounted `/model-install`, catalog-bound
  root/member metadata, package-release-independent resource identity, unsafe
  control/metadata symlinks (including forced replacement), non-shared modes,
  and launcher rejection of garbage/tampered/empty roots.
- a tiny offline `dorado trim --sequencing-kit ... --emit-fastq` path on a synthetic FASTQ file.
- a tiny offline `dorado aligner` FASTA/FASTQ path.
- dynamic-library resolution for the main Dorado executable during image build.

The final manifest contains 11 executable-existence assertions and ten test
commands. All 21 exact commands passed in fresh, network-disabled Docker and
Podman containers, in non-root read-only-root proxies with only `/tmp` writable,
and through the actual read-only Apptainer 1.5.3 amd64 SIF as UID/GID 1000. The
canonical TAFFISH wrapper then passed real writable `/model-install` and
read-only `/models/dorado` binds for all three backends. These resource checks
used a catalog-consistent synthetic fixture and do not claim a real ONT model or
scientific basecalling result.

Metadata smoke deliberately does not import production models, run GPU basecalling, run
large POD5 datasets, call variants, polish assemblies, or validate scientific
accuracy on real sequencing data. The 2.1.2 `summary` and HAC determinism fixes
require compatible production models and dedicated datasets, so those
regressions remain upstream-validated rather than being recreated by this
lightweight offline smoke.

## License and Citation

TAFFISH app packaging is Apache-2.0.

Upstream Dorado is distributed under the Oxford Nanopore Technologies PLC Public
License, v1.0. Its grant is limited to the license-defined `Research Purposes`;
it is not a general permissive software license. Users and redistributors
should review the complete upstream terms before use or distribution. The
complete license for the packaged upstream tag is:

<https://github.com/nanoporetech/dorado/blob/v2.1.2/LICENCE.txt>

That license identifies covered Dorado software; it is not automatically
extended here to independent model archives. Official model-download
documentation and the source-derived catalog were audited, but no authoritative
separate terms were found that establish third-party automatic acquisition or
site sharing. Consequently the helper accepts only independently obtained local
archives and requires explicit authorization confirmation; site reuse must be
separately authorized under the organization's applicable ONT terms. TAFFISH
does not embed or redistribute model archives and claims no such right.

The official upstream repository is:

<https://github.com/nanoporetech/dorado>

Suggested repository citation (no separate upstream paper is asserted here):

> Oxford Nanopore Technologies. Dorado: Oxford Nanopore's basecaller.
> <https://github.com/nanoporetech/dorado>

Detailed Dorado documentation is available at:

<https://software-docs.nanoporetech.com/dorado/latest/>
