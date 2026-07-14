#!/bin/sh
set -eu

mode="${1:-all}"

run_help() {
    dorado trim --help 2>&1 | grep -F -- "--sequencing-kit" >/dev/null
    dorado aligner --help 2>&1 | grep -F -- "--mm2-opts" >/dev/null
    dorado summary --help 2>&1 | grep -F -- "--recursive" >/dev/null
    dorado demux --help 2>&1 | grep -F -- "--kit-name" >/dev/null
}

run_trim() {
    tmp="/tmp/taf-dorado-trim-$$"
    rm -rf "$tmp"
    mkdir -p "$tmp"
    cd "$tmp"
    printf '%s\n' "@read1" "ACGTACGTACGTACGTACGT" "+" "####################" > reads.fq
    dorado trim reads.fq --sequencing-kit SQK-LSK114 --emit-fastq > trimmed.fq 2>trim.log
    test -s trimmed.fq
    grep -F "@read1" trimmed.fq >/dev/null
    rm -rf "$tmp"
}

run_aligner() {
    tmp="/tmp/taf-dorado-aligner-$$"
    rm -rf "$tmp"
    mkdir -p "$tmp"
    cd "$tmp"
    printf '%s\n' ">chr1" "ACGTACGTACGTACGTACGTACGTACGTACGT" > ref.fa
    printf '%s\n' "@read1" "ACGTACGTACGTACGT" "+" "################" > reads.fq
    dorado aligner ref.fa reads.fq > aligned.bam 2>aligner.log
    test -s aligned.bam
    rm -rf "$tmp"
}

case "$mode" in
    help)
        run_help
        ;;
    trim)
        run_trim
        ;;
    aligner)
        run_aligner
        ;;
    all)
        run_help
        run_trim
        run_aligner
        ;;
    *)
        echo "usage: dorado-smoke.sh [help|trim|aligner|all]" >&2
        exit 2
        ;;
esac
