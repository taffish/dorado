FROM debian:12-slim AS fetcher

ENV DEBIAN_FRONTEND=noninteractive
ARG DORADO_VERSION=2.0.1
ARG DORADO_ARCHIVE=dorado-2.0.1-linux-x64
ARG DORADO_URL=https://cdn.oxfordnanoportal.com/software/analysis/dorado-2.0.1-linux-x64.tar.gz
ARG DORADO_TARBALL_SIZE=3455266777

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
    curl -fsSL "${DORADO_URL}" -o dorado.tar.gz; \
    test "$(stat -c %s dorado.tar.gz)" -eq "${DORADO_TARBALL_SIZE}"; \
    mkdir -p /opt; \
    tar -xzf dorado.tar.gz -C /opt; \
    mv "/opt/${DORADO_ARCHIVE}" /opt/dorado; \
    mkdir -p /opt/dorado/share/doc/dorado /opt/dorado/share/licenses/dorado; \
    if [ -f /opt/dorado/README.md ]; then cp /opt/dorado/README.md /opt/dorado/share/doc/dorado/README.md; fi; \
    if [ -f /opt/dorado/LICENCE.txt ]; then cp /opt/dorado/LICENCE.txt /opt/dorado/share/licenses/dorado/LICENCE.txt; fi; \
    if [ -f /opt/dorado/LICENSE.txt ]; then cp /opt/dorado/LICENSE.txt /opt/dorado/share/licenses/dorado/LICENSE.txt; fi; \
    printf '%s\n' \
      "Dorado ${DORADO_VERSION} packaged for TAFFISH from the official Oxford Nanopore linux-x64 binary archive." \
      "Source: ${DORADO_URL}" \
      "Archive size: ${DORADO_TARBALL_SIZE} bytes" \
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

FROM debian:12-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN set -eux; \
    for try in 1 2 3 4 5; do \
      if apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=30 update && \
         apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=30 install -y --no-install-recommends \
           bash \
           ca-certificates \
           coreutils \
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
      "Official license file: https://github.com/nanoporetech/dorado/blob/v2.0.1/LICENCE.txt" \
      > /opt/dorado/share/licenses/dorado/UPSTREAM-LICENSE-NOTICE.txt; \
    dorado --version 2>&1 | grep -Fx "2.0.1+bf630305" >/dev/null; \
    dorado --help 2>&1 | grep -F "basecaller" >/dev/null; \
    dorado --help 2>&1 | grep -F "download" >/dev/null; \
    dorado basecaller --help 2>&1 | grep -F -- "--device" >/dev/null; \
    dorado download --help 2>&1 | grep -F -- "--model" >/dev/null; \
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
