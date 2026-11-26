FROM debian:12-slim@sha256:88200866dfff7ea7f5cbcb6ec7c8a701889efe6fe859fe64d6990e4b07ea4171 AS fetcher

ENV DEBIAN_FRONTEND=noninteractive
ARG DORADO_VERSION=2.2.0
ARG DORADO_ARCHIVE=dorado-2.2.0-linux-x64
ARG DORADO_URL=https://cdn.oxfordnanoportal.com/software/analysis/dorado-2.2.0-linux-x64.tar.gz
ARG DORADO_SOURCE_URL=https://github.com/nanoporetech/dorado/archive/refs/tags/v2.2.0.tar.gz
ARG DORADO_TAG_COMMIT=645d4e4fa64d8e964f1663a22cacd0b934281178
ARG DORADO_TARBALL_SIZE=3473625059

# The base digest pins the rootfs, not the live Debian package indexes. If a
# repository drifts or retires packages, audit a new successor's package set;
# do not silently substitute an unverified mirror or rewrite a published tag.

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

ARG DORADO_TARBALL_SHA256=c2376701a48bc6227a9cb5ad1d0b9ada60b5f3c8760a657066131fdf0d9545c4
ARG DORADO_FETCH_URL=${DORADO_URL}

# CDN/tag URLs may be replaced or retired. Exact bytes and size are checked;
# an authorized transport mirror must serve this same checksum. On mismatch,
# stop and obtain the original archive or audit a new successor/checksum.

RUN set -eux; \
    curl --http1.1 -fSL --retry 5 --retry-delay 10 --retry-all-errors \
      "${DORADO_FETCH_URL}" -o dorado.tar.gz; \
    test "$(stat -c %s dorado.tar.gz)" -eq "${DORADO_TARBALL_SIZE}"; \
    echo "${DORADO_TARBALL_SHA256}  dorado.tar.gz" | sha256sum -c -; \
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
    find /opt/dorado/bin /opt/dorado/lib -type f \( -name 'dorado' -o -name '*.so' -o -name '*.so.*' \) -exec strip --strip-unneeded '{}' +; \
    rm -f dorado.tar.gz

ARG DORADO_SOURCE_SIZE=14447874
ARG DORADO_SOURCE_SHA256=47e711c084ffde02c41c363668af01e4af4a2474660fdbd3b6f27838f7c1e5b5

RUN set -eux; \
    curl --http1.1 -fSL --retry 5 --retry-delay 5 --retry-all-errors \
      "${DORADO_SOURCE_URL}" -o dorado-source.tar.gz; \
    test "$(stat -c %s dorado-source.tar.gz)" -eq "${DORADO_SOURCE_SIZE}"; \
    echo "${DORADO_SOURCE_SHA256}  dorado-source.tar.gz" | sha256sum -c -; \
    mkdir -p source; \
    tar -xzf dorado-source.tar.gz -C source --strip-components=3 \
      "dorado-${DORADO_VERSION}/dorado/models/models.cpp"; \
    test -s source/models.cpp; \
    rm -f dorado-source.tar.gz

ARG DORADO_LICENSE_URL=https://raw.githubusercontent.com/nanoporetech/dorado/645d4e4fa64d8e964f1663a22cacd0b934281178/LICENCE.txt
ARG DORADO_LICENSE_SHA256=388749296644ff018d61657307737735d6dfe068a41caf75d322368aec6ae57d
ARG INTERVALTREE_LICENSE_URL=https://raw.githubusercontent.com/nanoporetech/dorado/645d4e4fa64d8e964f1663a22cacd0b934281178/dorado/3rdparty/intervaltree/LICENSE
ARG INTERVALTREE_LICENSE_SHA256=d43d6c476bfd98039cc741bec807e82767df7ae12a95a0dd4b013b4d1b98c86a

# Immutable commit URLs identify these notices, but hosting availability is
# not guaranteed. Recover the exact notices from the verified source archive.

RUN set -eux; \
    curl --http1.1 -fSL --retry 5 --retry-delay 5 --retry-all-errors \
      "${DORADO_LICENSE_URL}" -o /opt/dorado/share/licenses/dorado/LICENCE.txt; \
    curl --http1.1 -fSL --retry 5 --retry-delay 5 --retry-all-errors \
      "${INTERVALTREE_LICENSE_URL}" -o /opt/dorado/share/licenses/dorado/INTERVALTREE-LICENSE.txt; \
    echo "${DORADO_LICENSE_SHA256}  /opt/dorado/share/licenses/dorado/LICENCE.txt" | sha256sum -c -; \
    echo "${INTERVALTREE_LICENSE_SHA256}  /opt/dorado/share/licenses/dorado/INTERVALTREE-LICENSE.txt" | sha256sum -c -; \
    printf '%s\n' \
      "Archive SHA256: ${DORADO_TARBALL_SHA256}" \
      "Source archive SHA256: ${DORADO_SOURCE_SHA256}" \
      >> /opt/dorado/share/doc/dorado/source.txt

FROM debian:12-slim@sha256:88200866dfff7ea7f5cbcb6ec7c8a701889efe6fe859fe64d6990e4b07ea4171

ENV DEBIAN_FRONTEND=noninteractive
ARG DORADO_VERSION=2.2.0
ARG DORADO_RUNTIME_VERSION=2.2.0+645d4e4
ARG DORADO_APP_RELEASE=2.2.0-r1
ARG DORADO_SOURCE_URL=https://github.com/nanoporetech/dorado/archive/refs/tags/v2.2.0.tar.gz
ARG DORADO_SOURCE_SHA256=47e711c084ffde02c41c363668af01e4af4a2474660fdbd3b6f27838f7c1e5b5
ARG DORADO_TAG_COMMIT=645d4e4fa64d8e964f1663a22cacd0b934281178
ARG DORADO_MODEL_COUNT=166
ARG DORADO_MODEL_NAME_SET_SHA256=4aeaa27253cc556bfec309509df6d12124435d9d129d6165775fc108dfae2945

# Runtime APT packages are resolved from live Debian indexes, not an input lock.
# For future rebuild drift, inspect exact package versions and rerun the current
# native/backend gates in a successor; never bypass checksum or version checks.
RUN set -eux; \
    for try in 1 2 3 4 5; do \
      if apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=30 update && \
         apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=30 install -y --no-install-recommends \
           bash \
           ca-certificates \
           coreutils \
           curl \
           grep \
           libc6 \
           libgcc-s1 \
           libgomp1 \
           libstdc++6 \
           python3; then \
        break; \
      fi; \
      if [ "$try" = 5 ]; then exit 1; fi; \
      rm -rf /var/lib/apt/lists/*; \
      sleep 10; \
    done; \
    rm -rf /var/lib/apt/lists/*

COPY --from=fetcher /opt/dorado /opt/dorado
COPY --from=fetcher /tmp/dorado-build/source/models.cpp /tmp/dorado-models.cpp
COPY docker/build-dorado-model-catalog.py /tmp/build-dorado-model-catalog.py
COPY docker/dorado-download-models /usr/local/bin/dorado-download-models
COPY docker/dorado-wrapper /usr/local/bin/dorado
COPY docker/dorado-smoke.sh /opt/dorado/share/testdata/dorado-smoke.sh

# Model names/checksums are fixed by source and runtime; the CDN can disappear.
# No models are bundled/downloaded here. Caller-authorized local archives must
# match this catalog, and a new catalog requires a separately validated update.

RUN set -eux; \
    chmod 0755 \
      /opt/dorado/share/testdata/dorado-smoke.sh \
      /usr/local/bin/dorado \
      /usr/local/bin/dorado-download-models; \
    chmod 0755 /opt /opt/dorado /opt/dorado/share /opt/dorado/share/testdata /usr/local /usr/local/bin; \
    chmod a+r /opt/dorado/share/testdata/dorado-smoke.sh; \
    mkdir -p /opt/dorado/share/dorado; \
    /opt/dorado/bin/dorado download --list-yaml > /tmp/dorado-model-list.yaml; \
    python3 /tmp/build-dorado-model-catalog.py \
      --models-cpp /tmp/dorado-models.cpp \
      --runtime-list /tmp/dorado-model-list.yaml \
      --output /opt/dorado/share/dorado/model-catalog.json \
      --dorado-version "${DORADO_VERSION}" \
      --runtime-version "${DORADO_RUNTIME_VERSION}" \
      --app-release "${DORADO_APP_RELEASE}" \
      --source-commit "${DORADO_TAG_COMMIT}" \
      --source-archive-url "${DORADO_SOURCE_URL}" \
      --source-archive-sha256 "${DORADO_SOURCE_SHA256}" \
      --expected-count "${DORADO_MODEL_COUNT}" \
      --expected-name-set-sha256 "${DORADO_MODEL_NAME_SET_SHA256}"; \
    cd /opt/dorado/share/dorado; \
    sha256sum model-catalog.json > model-catalog.json.sha256; \
    cd /; \
    rm -f /tmp/build-dorado-model-catalog.py /tmp/dorado-model-list.yaml /tmp/dorado-models.cpp; \
    printf '%s\n' \
      "Dorado upstream license: Oxford Nanopore Technologies PLC Public License, v2.0." \
      "The grant is limited to Research Purposes and Nanopore Data as defined upstream." \
      "Official license file: https://github.com/nanoporetech/dorado/blob/v2.2.0/LICENCE.txt" \
      > /opt/dorado/share/licenses/dorado/UPSTREAM-LICENSE-NOTICE.txt; \
    printf '%s\n' \
      "Dorado 2.2.0 model-resource license audit:" \
      "Official Dorado documentation describes CDN download and directory reuse but does not publish separate model-resource terms." \
      "The Dorado software license is not asserted to cover independent model archives." \
      "The TAFFISH helper performs no model download and imports only a caller-supplied local archive after explicit authorization confirmation." \
      "Site reuse is permitted by this helper only when the organization has separately confirmed that its applicable ONT terms authorize it." \
      "TAFFISH does not embed or redistribute model archives and claims no redistribution right." \
      > /opt/dorado/share/licenses/dorado/MODEL-RESOURCE-NOTICE.txt; \
    test -s /opt/dorado/share/licenses/dorado/LICENCE.txt; \
    grep -F "Research Purposes" /opt/dorado/share/licenses/dorado/LICENCE.txt >/dev/null; \
    test -s /opt/dorado/share/licenses/dorado/INTERVALTREE-LICENSE.txt; \
    /opt/dorado/bin/dorado --licences > /opt/dorado/share/licenses/dorado/THIRD-PARTY-LICENSES.txt; \
    test -s /opt/dorado/share/licenses/dorado/THIRD-PARTY-LICENSES.txt; \
    grep -F "claims no redistribution right" \
      /opt/dorado/share/licenses/dorado/MODEL-RESOURCE-NOTICE.txt >/dev/null; \
    dorado_runtime_version="$(dorado --version)"; \
    printf '%s\n' "${dorado_runtime_version}"; \
    test "${dorado_runtime_version}" = "2.2.0+645d4e4"; \
    curl --version >/dev/null; \
    dorado --help 2>&1 | grep -F "basecaller" >/dev/null; \
    dorado --help 2>&1 | grep -F "download" >/dev/null; \
    dorado basecaller --help 2>&1 | grep -F -- "--device" >/dev/null; \
    dorado download --help 2>&1 | grep -F -- "--model" >/dev/null; \
    dorado download --list-structured 2>/dev/null | grep -F "simplex_models" >/dev/null; \
    dorado smallvar --help 2>&1 | grep -F -- "--gvcf" >/dev/null; \
    dorado smallvar --help 2>&1 | grep -F -- "--hemizygous-regions" >/dev/null; \
    dorado-download-models --list-models >/dev/null; \
    ldd /opt/dorado/bin/dorado > /tmp/dorado-ldd.txt; \
    if grep -F "not found" /tmp/dorado-ldd.txt; then exit 1; fi; \
    rm -f /tmp/dorado-ldd.txt

WORKDIR /root

ENV TAFFISH_ENV=TAFFISH
ENV TAFFISH_NAME=dorado
ENV PYTHONDONTWRITEBYTECODE=1
ENV PATH=/usr/local/bin:/opt/dorado/bin:${PATH}
