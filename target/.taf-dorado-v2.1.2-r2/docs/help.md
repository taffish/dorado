dorado 2.1.2-r2

Purpose:
  Run Oxford Nanopore Dorado basecalling and read-processing commands.

Usage:
  taf-dorado -- --help
  taf-dorado dorado COMMAND [OPTIONS]
  taf-dorado dorado-download-models --help

Import one exact model for one user (replace MODEL):
  MODEL=dna_r10.4.1_e8.2_400bps_hac@v6.0.0
  ROOT="$HOME/.local/share/taffish/models/dorado"
  mkdir -p "$ROOT/imports"
  Independently obtain the authorized exact MODEL.zip and put it in ROOT/imports.
  TAFFISH_DORADO_MODEL_INSTALL_ROOT="$ROOT" \
    taf-dorado dorado-download-models --dry-run --model "$MODEL"
  TAFFISH_DORADO_MODEL_INSTALL_ROOT="$ROOT" \
    taf-dorado dorado-download-models --archive-dir /model-install/imports \
    --model "$MODEL" --confirm-authorized-local-import
  Set TAFFISH_CONTAINER_BACKEND=docker, podman, or apptainer as needed.
Import once for authorized site reuse:
  Only do this if your organization's ONT terms authorize internal site sharing.
  Have an administrator create ROOT=/usr/local/share/taffish/models/dorado,
  place the independently obtained ZIP in ROOT/imports, and run the same import
  command with TAFFISH_DORADO_MODEL_INSTALL_ROOT="$ROOT". Then remove ordinary-user
  write access. Users need no sudo, network, or write permission at run time.

Repair an incomplete root:
  TAFFISH_DORADO_MODEL_AUTO_MOUNT=0 \
  TAFFISH_DORADO_MODEL_INSTALL_ROOT="$ROOT" \
    taf-dorado dorado-download-models --archive-dir /model-install/imports \
    --model "$MODEL" --force --confirm-authorized-local-import

Use a prepared model:
  taf-dorado dorado basecaller /models/dorado/MODEL pod5s/ \
    --device cpu > calls.bam
  taf-dorado dorado aligner ref.fa calls.bam > aligned.bam
  taf-dorado dorado summary calls.bam > summary.tsv

Model root behavior:
  Models are not in the image, and the TAFFISH helper performs no model download.
  It imports only exact repeatable --model IDs from caller-supplied fixed ZIPs.
  Discovery order is TAFFISH_DORADO_MODEL_PATH, personal, /usr/local, then /opt.
  Host paths may not contain whitespace, comma, colon, or glob characters.
  TAFFISH_DORADO_MODEL_AUTO_MOUNT=0 disables automatic mounting.
  Auto-mount exposes /models/dorado but never chooses a model for you.
  Deep-validate: taf-dorado dorado-download-models --verify-only --model-root /models/dorado.

Backend examples for an explicit prepared root:
  TAFFISH_DORADO_MODEL_PATH=/abs/models/2.1.2 \
    TAFFISH_CONTAINER_BACKEND=docker taf-dorado dorado --version
  TAFFISH_DORADO_MODEL_PATH=/abs/models/2.1.2 \
    TAFFISH_CONTAINER_BACKEND=podman taf-dorado dorado --version
  TAFFISH_DORADO_MODEL_PATH=/abs/models/2.1.2 \
    TAFFISH_CONTAINER_BACKEND=apptainer taf-dorado dorado --version
  Docker/Podman amd64 emulation and the actual Apptainer amd64 SIF were tested; Apptainer has no native arm64 payload.
  Fallback: TAFFISH_DORADO_MODEL_AUTO_MOUNT=0 \
    TAFFISH_APPTAINER_RUN_ARGS="--bind /abs/models/2.1.2:/models/dorado:ro" \
    TAFFISH_CONTAINER_BACKEND=apptainer taf-dorado dorado --version

NVIDIA GPU syntax (not runtime-validated here):
  TAFFISH_DOCKER_RUN_ARGS="--gpus all" TAFFISH_CONTAINER_BACKEND=docker \
    taf-dorado dorado basecaller /models/dorado/MODEL pod5s/ \
    --device cuda:all > calls.bam
  TAFFISH_PODMAN_RUN_ARGS="--device nvidia.com/gpu=all" \
    TAFFISH_CONTAINER_BACKEND=podman taf-dorado dorado basecaller \
    /models/dorado/MODEL pod5s/ --device cuda:all > calls.bam
  TAFFISH_APPTAINER_RUN_ARGS="--nv" TAFFISH_CONTAINER_BACKEND=apptainer \
    taf-dorado dorado basecaller /models/dorado/MODEL pod5s/ \
    --device cuda:all > calls.bam
  No NVIDIA host was available. CPU is the non-GPU fallback, but model-dependent
  CPU basecalling was not validated for this release.

Network and license boundary:
  Normal analysis validates prepared roots and blocks implicit model downloads.
  The normal launcher has no opt-out, but it is not a container security boundary;
  direct /opt/dorado/bin/dorado use bypasses validation and produces no receipt.
  No authoritative separate model-resource terms were found. The helper neither
  downloads nor redistributes models; import/reuse requires separate authorization.

Inputs and outputs:
  basecaller takes an exact model path and POD5 input. Commands document their
  inputs in COMMAND --help. Most output streams to stdout; demux and smallvar can
  write output directories.

More help:
  taf-dorado dorado basecaller --help
  https://github.com/taffish/dorado#readme
  https://software-docs.nanoporetech.com/dorado/latest/
