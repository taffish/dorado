FROM debian:12-slim AS fetcher

ENV DEBIAN_FRONTEND=noninteractive
ARG DORADO_VERSION=2.1.1
ARG DORADO_ARCHIVE=dorado-2.1.1-linux-x64
ARG DORADO_URL=https://cdn.oxfordnanoportal.com/software/analysis/dorado-2.1.1-linux-x64.tar.gz
ARG DORADO_SOURCE_URL=https://github.com/nanoporetech/dorado/archive/refs/tags/v2.1.1.tar.gz
ARG DORADO_TAG_COMMIT=d66c17c657a55eaa2a6e3b5551cc83fd0a4a28b5
ARG DORADO_TARBALL_SIZE=3466618042

RUN set -eux; \
    for try in 1 2 3 4 5; do \
      if apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=30 update && \
         apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=30 install -y --no-install-recommends \
           binutils \
           ca-certificates \
           coreutils \
           curl \
           gzip \
           tar; then \
        break; \
      fi; \
      if [ "$try" = 5 ]; then exit 1; fi; \
      rm -rf /var/lib/apt/lists/*; \
      sleep 10; \
    done; \
    rm -rf /var/lib/apt/lists/*

WORKDIR /tmp/dorado-build

RUN set -eux; \
    curl --http1.1 -fSL --retry 5 --retry-delay 10 --retry-all-errors \
      "${DORADO_URL}" -o dorado.tar.gz; \
    test "$(stat -c %s dorado.tar.gz)" -eq "${DORADO_TARBALL_SIZE}"; \
    sha256sum dorado.tar.gz; \
    mkdir -p /opt; \
    tar -xzf dorado.tar.gz -C /opt; \
    mv "/opt/${DORADO_ARCHIVE}" /opt/dorado; \
    mkdir -p /opt/dorado/share/doc/dorado /opt/dorado/share/licenses/dorado; \
    if [ -f /opt/dorado/README.md ]; then cp /opt/dorado/README.md /opt/dorado/share/doc/dorado/README.md; fi; \
    if [ -f /opt/dorado/LICENCE.txt ]; then cp /opt/dorado/LICENCE.txt /opt/dorado/share/licenses/dorado/LICENCE.txt; fi; \
    if [ -f /opt/dorado/LICENSE.txt ]; then cp /opt/dorado/LICENSE.txt /opt/dorado/share/licenses/dorado/LICENSE.txt; fi; \
    printf '%s\n' \
      "Dorado ${DORADO_VERSION} packaged for TAFFISH from the official Oxford Nanopore linux-x64 binary archive." \
      "Binary archive: ${DORADO_URL}" \
      "Archive size: ${DORADO_TARBALL_SIZE} bytes" \
      "Exact upstream source: ${DORADO_SOURCE_URL}" \
      "Upstream tag commit: ${DORADO_TAG_COMMIT}" \
      "The archive is official but does not publish a stable upstream SHA256 in the GitHub release metadata." \
      > /opt/dorado/share/doc/dorado/source.txt; \
    find /opt/dorado -type f -name '*.a' -delete; \
    find /opt/dorado -type f -name '*.pyc' -delete; \
    find /opt/dorado -type d -name '__pycache__' -prune -exec rm -rf '{}' +; \
    for lib in \
      libcudnn \
      libcudnn_adv \
      libcudnn_cnn \
      libcudnn_engines_precompiled \
      libcudnn_engines_runtime_compiled \
      libcudnn_graph \
      libcudnn_heuristic \
      libcudnn_ops; do \
      if [ -e "/opt/dorado/lib/${lib}.so.9" ]; then \
        ln -snf "${lib}.so.9" "/opt/dorado/lib/${lib}.so"; \
      fi; \
    done; \
    find /opt/dorado/bin /opt/dorado/lib -type f \( -name 'dorado' -o -name '*.so' -o -name '*.so.*' \) -exec strip --strip-unneeded '{}' +

ARG DORADO_TARBALL_SHA256=531f54e75cff0fde4ff73cf9600d28eb656de0ff235dca9e7a93656acdfc7409
ARG DORADO_LICENSE_URL=https://raw.githubusercontent.com/nanoporetech/dorado/d66c17c657a55eaa2a6e3b5551cc83fd0a4a28b5/LICENCE.txt
ARG DORADO_LICENSE_SHA256=802c641faac119489d698815722934d12de40f1b88f995d84c5a30162f99a2c8
ARG INTERVALTREE_LICENSE_URL=https://raw.githubusercontent.com/nanoporetech/dorado/d66c17c657a55eaa2a6e3b5551cc83fd0a4a28b5/dorado/3rdparty/intervaltree/LICENSE
ARG INTERVALTREE_LICENSE_SHA256=d43d6c476bfd98039cc741bec807e82767df7ae12a95a0dd4b013b4d1b98c86a
ARG KADAYASHI_KLIB_LICENSE_URL=https://raw.githubusercontent.com/nanoporetech/dorado/d66c17c657a55eaa2a6e3b5551cc83fd0a4a28b5/dorado/3rdparty/kadayashi/src/LICENSE_klib.txt
ARG KADAYASHI_KLIB_LICENSE_SHA256=425d4ecfa7384a9d8e3c561bdfa7e6f15c93bdfcaa8423e58f7ec292a0b8e217

RUN set -eux; \
    echo "${DORADO_TARBALL_SHA256}  /tmp/dorado-build/dorado.tar.gz" | sha256sum -c -; \
    curl --http1.1 -fSL --retry 5 --retry-delay 5 --retry-all-errors \
      "${DORADO_LICENSE_URL}" -o /opt/dorado/share/licenses/dorado/LICENCE.txt; \
    curl --http1.1 -fSL --retry 5 --retry-delay 5 --retry-all-errors \
      "${INTERVALTREE_LICENSE_URL}" -o /opt/dorado/share/licenses/dorado/INTERVALTREE-LICENSE.txt; \
    curl --http1.1 -fSL --retry 5 --retry-delay 5 --retry-all-errors \
      "${KADAYASHI_KLIB_LICENSE_URL}" -o /opt/dorado/share/licenses/dorado/KADAYASHI-KLIB-LICENSE.txt; \
    echo "${DORADO_LICENSE_SHA256}  /opt/dorado/share/licenses/dorado/LICENCE.txt" | sha256sum -c -; \
    echo "${INTERVALTREE_LICENSE_SHA256}  /opt/dorado/share/licenses/dorado/INTERVALTREE-LICENSE.txt" | sha256sum -c -; \
    echo "${KADAYASHI_KLIB_LICENSE_SHA256}  /opt/dorado/share/licenses/dorado/KADAYASHI-KLIB-LICENSE.txt" | sha256sum -c -; \
    printf '%s\n' "Archive SHA256: ${DORADO_TARBALL_SHA256}" \
      >> /opt/dorado/share/doc/dorado/source.txt

FROM debian:12-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN set -eux; \
    for try in 1 2 3 4 5; do \
      if apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=30 update && \
         apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=30 install -y --no-install-recommends \
           bash \
           ca-certificates \
           coreutils \
           curl \
           findutils \
           grep \
           libc6 \
           libgcc-s1 \
           libgomp1 \
           libstdc++6 \
           sed; then \
        break; \
      fi; \
      if [ "$try" = 5 ]; then exit 1; fi; \
      rm -rf /var/lib/apt/lists/*; \
      sleep 10; \
    done; \
    rm -rf /var/lib/apt/lists/*

COPY --from=fetcher /opt/dorado /opt/dorado
COPY docker/dorado-smoke.sh /opt/dorado/share/testdata/dorado-smoke.sh

RUN set -eux; \
    chmod 0755 /opt/dorado/share/testdata/dorado-smoke.sh; \
    ln -s /opt/dorado/bin/dorado /usr/local/bin/dorado; \
    printf '%s\n' \
      "Dorado upstream license: Oxford Nanopore Technologies PLC Public License, v1.0." \
      "Official license file: https://github.com/nanoporetech/dorado/blob/v2.1.1/LICENCE.txt" \
      > /opt/dorado/share/licenses/dorado/UPSTREAM-LICENSE-NOTICE.txt; \
    test -s /opt/dorado/share/licenses/dorado/LICENCE.txt; \
    grep -F "Research Purposes" /opt/dorado/share/licenses/dorado/LICENCE.txt >/dev/null; \
    test -s /opt/dorado/share/licenses/dorado/INTERVALTREE-LICENSE.txt; \
    test -s /opt/dorado/share/licenses/dorado/KADAYASHI-KLIB-LICENSE.txt; \
    dorado_runtime_version="$(dorado --version 2>&1)"; \
    printf '%s\n' "${dorado_runtime_version}"; \
    test "${dorado_runtime_version}" = "2.1.1+d66c17c"; \
    curl --version >/dev/null; \
    dorado --help 2>&1 | grep -F "basecaller" >/dev/null; \
    dorado --help 2>&1 | grep -F "download" >/dev/null; \
    dorado basecaller --help 2>&1 | grep -F -- "--device" >/dev/null; \
    dorado download --help 2>&1 | grep -F -- "--model" >/dev/null; \
    dorado smallvar --help 2>&1 | grep -F -- "--gvcf" >/dev/null; \
    dorado smallvar --help 2>&1 | grep -F -- "--hemizygous-regions" >/dev/null; \
    /opt/dorado/share/testdata/dorado-smoke.sh help; \
    /opt/dorado/share/testdata/dorado-smoke.sh trim; \
    /opt/dorado/share/testdata/dorado-smoke.sh aligner; \
    ldd /opt/dorado/bin/dorado > /tmp/dorado-ldd.txt; \
    if grep -F "not found" /tmp/dorado-ldd.txt; then exit 1; fi; \
    rm -rf /tmp/taf-dorado-* /tmp/dorado-ldd.txt

WORKDIR /root

ENV TAFFISH_ENV=TAFFISH
ENV TAFFISH_NAME=dorado
ENV PATH=/opt/dorado/bin:${PATH}
