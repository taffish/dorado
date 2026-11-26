dorado 2.2.0-r1

Purpose:
  Run Oxford Nanopore Dorado analysis and read-processing commands.
  Upstream license v2.0 limits use to Research Purposes and Nanopore Data.

Usage:
  taf-dorado -- --help
  taf-dorado dorado COMMAND [OPTIONS]
  taf-dorado dorado-download-models --help
  Set TAFFISH_CONTAINER_BACKEND=docker, podman, or apptainer as needed.

Import an authorized model for one user:
  MODEL=dna_r10.4.1_e8.2_400bps_hac@v6.1.0
  ROOT="$HOME/.local/share/taffish/models/dorado"
  mkdir -p "$ROOT/imports"
  Independently obtain the authorized ZIP at "$ROOT/imports/$MODEL.zip".
  TAFFISH_DORADO_MODEL_INSTALL_ROOT="$ROOT" \
    taf-dorado dorado-download-models --dry-run --model "$MODEL"
  TAFFISH_DORADO_MODEL_INSTALL_ROOT="$ROOT" \
    taf-dorado dorado-download-models --archive-dir /model-install/imports \
    --model "$MODEL" --confirm-authorized-local-import

Import once for authorized site reuse:
  First confirm that your ONT terms authorize internal sharing.
  ROOT=/usr/local/share/taffish/models/dorado
  sudo install -d -m 0755 -o "$(id -u)" -g "$(id -g)" "$ROOT" "$ROOT/imports"
  Place the authorized ZIP in "$ROOT/imports", then run the import above.
  Only the administrator owns writable files; ordinary users need no sudo.

Use prepared resources:
  taf-dorado dorado basecaller \
    /models/dorado/dna_r10.4.1_e8.2_400bps_hac@v6.1.0 pod5s/ \
    --device cpu > calls.bam
  taf-dorado dorado aligner ref.fa calls.bam > aligned.bam
  taf-dorado dorado summary calls.bam > summary.tsv
  taf-dorado dorado trim reads.fq --sequencing-kit SQK-LSK114 \
    --emit-fastq > trimmed.fq

Model discovery and checks:
  Models are not bundled. The helper performs no network download.
  Repeat --model with exact IDs from: taf-dorado dorado-download-models --list-models
  The version root is 2.2.0; never reuse an older version root as if it were new.
  Discovery: TAFFISH_DORADO_MODEL_PATH, personal, /usr/local, then /opt.
  Prepared roots are mounted read-only at /models/dorado and fully validated.
  Valid symlinks are resolved; missing, broken or corrupt roots fail explicitly.
  Resource mount paths cannot contain whitespace, comma, colon or glob characters.
  Pass spaced paths as "'reads with spaces.fq'"; host redirects use normal quotes.
  TAFFISH_DORADO_MODEL_AUTO_MOUNT=0 disables automatic model mounting.
  Auto-mount never selects a model; pass an exact /models/dorado/MODEL path.
  taf-dorado dorado-download-models --verify-only --model-root /models/dorado

Repair a selected payload with intact metadata:
  TAFFISH_DORADO_MODEL_AUTO_MOUNT=0 TAFFISH_DORADO_MODEL_INSTALL_ROOT="$ROOT" \
    taf-dorado dorado-download-models --archive-dir /model-install/imports \
    --model "$MODEL" --force --confirm-authorized-local-import
  Force does not bypass other members' validation or remove old recovery data.
  For damaged root metadata or retained staging, preserve the old root and
  import into a new empty root; inspect recovery paths before removal.

Explicit root and backend:
  TAFFISH_DORADO_MODEL_PATH=/abs/models/2.2.0 \
    TAFFISH_CONTAINER_BACKEND=apptainer taf-dorado dorado --version
  The same override works with docker and podman. This image is linux/amd64.

Optional NVIDIA GPU (requires host runtime configuration):
  TAFFISH_DOCKER_RUN_ARGS="--gpus all" TAFFISH_CONTAINER_BACKEND=docker \
    taf-dorado dorado basecaller /models/dorado/MODEL pod5s/ --device cuda:all > calls.bam
  TAFFISH_PODMAN_RUN_ARGS="--device nvidia.com/gpu=all" TAFFISH_CONTAINER_BACKEND=podman \
    taf-dorado dorado basecaller /models/dorado/MODEL pod5s/ --device cuda:all > calls.bam
  TAFFISH_APPTAINER_RUN_ARGS="--nv" TAFFISH_CONTAINER_BACKEND=apptainer \
    taf-dorado dorado basecaller /models/dorado/MODEL pod5s/ --device cuda:all > calls.bam
  CPU --device cpu needs no GPU mapping; command/model compatibility still applies.

Network and output behavior:
  Normal analysis blocks implicit model downloads; supply compatible local models.
  Explicit upstream download is manual setup and does not create TAFFISH metadata.
  Most output streams to stdout; demux/smallvar also support output directories.
  Check COMMAND --help for required inputs and options. No GUI service is started.

More help:
  https://github.com/taffish/dorado#readme
  https://software-docs.nanoporetech.com/dorado/latest/
