dorado 2.1.1-r1

Purpose:
  Oxford Nanopore Dorado analysis engine and basecaller. This app packages
  Dorado v2.1.1 from the official linux-x64 binary archive. Runtime reports
  version 2.1.1+d66c17c.

Usage:
  taf-dorado --help
  taf-dorado --version
  taf-dorado -- --help
  taf-dorado dorado --help
  taf-dorado dorado basecaller --help
  taf-dorado dorado download --help

Default upstream command:
  dorado

Common commands:
  taf-dorado dorado download --model dna_r10.4.1_e8.2_400bps_hac@v5.2.0 --directory dorado-models
  taf-dorado dorado basecaller \
    dorado-models/dna_r10.4.1_e8.2_400bps_hac@v5.2.0 \
    pod5s/ --device cpu > calls.bam
  taf-dorado dorado basecaller hac pod5s/ --device cuda:all > calls.bam
  taf-dorado dorado duplex sup pod5s/ > duplex.bam
  taf-dorado dorado aligner ref.fa calls.bam > aligned.bam
  taf-dorado dorado summary calls.bam > summary.tsv
  taf-dorado dorado demux --kit-name SQK-NBD114-24 --output-dir demux calls.bam
  taf-dorado dorado trim reads.fastq --sequencing-kit SQK-LSK114 --emit-fastq > trimmed.fastq
  taf-dorado dorado smallvar aligned.bam reference.fa \
    --models-directory dorado-models --gvcf --output-dir smallvar-out

Inputs:
  POD5/FAST5 data       Raw Oxford Nanopore signal files for basecalling.
  Dorado model          Model name, downloaded model directory, or explicit model path.
  FASTQ/BAM/CRAM        Existing reads for aligner, summary, demux, trim,
                        polish, smallvar, or related commands.
  Reference FASTA/MMI   Reference for aligner, basecalling with alignment,
                        polish, or variant calling.

Models:
  Models are not baked into this TAFFISH image. Dorado can auto-download
  models when network is available, but reproducible runs should download
  a model explicitly with dorado download and then use the local model path.
  The Dorado 2.1 series includes smallvar gVCF output via --gvcf and
  haploid-call regions via --hemizygous-regions. Version 2.1.1 fixes
  missing ALT alleles and incorrect genotypes in an edge case. These paths
  still require compatible input and models.
  The image includes curl for Dorado's model-downloader fallback.

GPU and CPU:
  Dorado is optimized for NVIDIA GPUs. CPU mode is available for some paths
  and can be selected with --device cpu, but basecalling can be slow. To expose
  NVIDIA GPUs to Docker, add a host runtime option such as:

    TAFFISH_DOCKER_RUN_ARGS="--gpus all" \
      TAFFISH_CONTAINER_BACKEND=docker \
      taf-dorado dorado basecaller hac pod5s/ > calls.bam

Platform:
  Native TAFFISH image platform is linux/amd64. Docker and Podman runs request
  linux/amd64 automatically. On arm64 hosts this is amd64 emulation, not native
  Linux arm64 or Jetson support.

Boundaries:
  This app packages the official linux-x64 Dorado archive. It does not package
  production model bundles, example datasets, reference genomes, GPU drivers,
  NVIDIA container runtime setup, Jetson/DGX Spark linux-arm64 builds, or
  macOS Metal support. Upstream's arm64 archives are hardware-specific, not
  generic replacements for this linux-x64 image.

Detailed documentation:
  https://software-docs.nanoporetech.com/dorado/latest/
  https://github.com/nanoporetech/dorado

License:
  TAFFISH packaging is Apache-2.0. Upstream Dorado uses the Oxford Nanopore
  Technologies PLC Public License v1.0, whose grant is limited to its defined
  Research Purposes. Review the complete upstream terms before use or
  redistribution. Bundled libtorch/CUDA/cuDNN components retain their separate
  vendor terms.

Wrapper options:
  taf-dorado --help       Show this TAFFISH help.
  taf-dorado --version    Show TAFFISH wrapper version.
  taf-dorado --compile    Print the generated wrapper shell.
  taf-dorado -- --help    Pass --help to the default upstream dorado command.
