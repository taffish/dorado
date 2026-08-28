FROM debian:12-slim@sha256:88200866dfff7ea7f5cbcb6ec7c8a701889efe6fe859fe64d6990e4b07ea4171 AS fetcher

ENV DEBIAN_FRONTEND=noninteractive
ARG DORADO_VERSION=2.1.2
ARG DORADO_ARCHIVE=dorado-2.1.2-linux-x64
ARG DORADO_URL=https://cdn.oxfordnanoportal.com/software/analysis/dorado-2.1.2-linux-x64.tar.gz
ARG DORADO_SOURCE_URL=https://github.com/nanoporetech/dorado/archive/refs/tags/v2.1.2.tar.gz
ARG DORADO_TAG_COMMIT=8b8fc5d36a9c0baab262a743cb175b5878e38ca6
ARG DORADO_TARBALL_SIZE=3466666099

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

ARG DORADO_TARBALL_SHA256=f4ed83acfb75cf07ffe8a0fc78e26828fc911fcfc8177920be6104e1d0e02485
ARG DORADO_FETCH_URL=${DORADO_URL}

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

ARG DORADO_SOURCE_SIZE=13633269
ARG DORADO_SOURCE_SHA256=a434a5685a8324a29911412280869bb1f035d8fe8140368f592e2b55efdc1570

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

ARG DORADO_LICENSE_URL=https://raw.githubusercontent.com/nanoporetech/dorado/8b8fc5d36a9c0baab262a743cb175b5878e38ca6/LICENCE.txt
ARG DORADO_LICENSE_SHA256=802c641faac119489d698815722934d12de40f1b88f995d84c5a30162f99a2c8
ARG INTERVALTREE_LICENSE_URL=https://raw.githubusercontent.com/nanoporetech/dorado/8b8fc5d36a9c0baab262a743cb175b5878e38ca6/dorado/3rdparty/intervaltree/LICENSE
ARG INTERVALTREE_LICENSE_SHA256=d43d6c476bfd98039cc741bec807e82767df7ae12a95a0dd4b013b4d1b98c86a
ARG KADAYASHI_KLIB_LICENSE_URL=https://raw.githubusercontent.com/nanoporetech/dorado/8b8fc5d36a9c0baab262a743cb175b5878e38ca6/dorado/3rdparty/kadayashi/src/LICENSE_klib.txt
ARG KADAYASHI_KLIB_LICENSE_SHA256=425d4ecfa7384a9d8e3c561bdfa7e6f15c93bdfcaa8423e58f7ec292a0b8e217

RUN set -eux; \
    curl --http1.1 -fSL --retry 5 --retry-delay 5 --retry-all-errors \
      "${DORADO_LICENSE_URL}" -o /opt/dorado/share/licenses/dorado/LICENCE.txt; \
    curl --http1.1 -fSL --retry 5 --retry-delay 5 --retry-all-errors \
      "${INTERVALTREE_LICENSE_URL}" -o /opt/dorado/share/licenses/dorado/INTERVALTREE-LICENSE.txt; \
    curl --http1.1 -fSL --retry 5 --retry-delay 5 --retry-all-errors \
      "${KADAYASHI_KLIB_LICENSE_URL}" -o /opt/dorado/share/licenses/dorado/KADAYASHI-KLIB-LICENSE.txt; \
    echo "${DORADO_LICENSE_SHA256}  /opt/dorado/share/licenses/dorado/LICENCE.txt" | sha256sum -c -; \
    echo "${INTERVALTREE_LICENSE_SHA256}  /opt/dorado/share/licenses/dorado/INTERVALTREE-LICENSE.txt" | sha256sum -c -; \
    echo "${KADAYASHI_KLIB_LICENSE_SHA256}  /opt/dorado/share/licenses/dorado/KADAYASHI-KLIB-LICENSE.txt" | sha256sum -c -; \
    printf '%s\n' \
      "Archive SHA256: ${DORADO_TARBALL_SHA256}" \
      "Source archive SHA256: ${DORADO_SOURCE_SHA256}" \
      >> /opt/dorado/share/doc/dorado/source.txt

FROM debian:12-slim@sha256:88200866dfff7ea7f5cbcb6ec7c8a701889efe6fe859fe64d6990e4b07ea4171

ENV DEBIAN_FRONTEND=noninteractive
ARG DORADO_VERSION=2.1.2
ARG DORADO_RUNTIME_VERSION=2.1.2+8b8fc5d
ARG DORADO_APP_RELEASE=2.1.2-r1
ARG DORADO_SOURCE_URL=https://github.com/nanoporetech/dorado/archive/refs/tags/v2.1.2.tar.gz
ARG DORADO_SOURCE_SHA256=a434a5685a8324a29911412280869bb1f035d8fe8140368f592e2b55efdc1570
ARG DORADO_TAG_COMMIT=8b8fc5d36a9c0baab262a743cb175b5878e38ca6
ARG DORADO_MODEL_COUNT=153
ARG DORADO_MODEL_NAME_SET_SHA256=25033e36fbfdeba21d138ff19e60baf36edfb0d9647cb54450753824af368971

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

RUN set -eux; \
    chmod 0755 \
      /opt/dorado/share/testdata/dorado-smoke.sh \
      /usr/local/bin/dorado \
      /usr/local/bin/dorado-download-models; \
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
      "Dorado upstream license: Oxford Nanopore Technologies PLC Public License, v1.0." \
      "Official license file: https://github.com/nanoporetech/dorado/blob/v2.1.2/LICENCE.txt" \
      > /opt/dorado/share/licenses/dorado/UPSTREAM-LICENSE-NOTICE.txt; \
    printf '%s\n' \
      "Dorado 2.1.2 model-resource license audit:" \
      "Official Dorado documentation describes CDN download and directory reuse but does not publish separate model-resource terms." \
      "The Dorado software license is not asserted to cover independent model archives." \
      "The TAFFISH helper performs no model download and imports only a caller-supplied local archive after explicit authorization confirmation." \
      "Site reuse is permitted by this helper only when the organization has separately confirmed that its applicable ONT terms authorize it." \
      "TAFFISH does not embed or redistribute model archives and claims no redistribution right." \
      > /opt/dorado/share/licenses/dorado/MODEL-RESOURCE-NOTICE.txt; \
    test -s /opt/dorado/share/licenses/dorado/LICENCE.txt; \
    grep -F "Research Purposes" /opt/dorado/share/licenses/dorado/LICENCE.txt >/dev/null; \
    test -s /opt/dorado/share/licenses/dorado/INTERVALTREE-LICENSE.txt; \
    test -s /opt/dorado/share/licenses/dorado/KADAYASHI-KLIB-LICENSE.txt; \
    grep -F "claims no redistribution right" \
      /opt/dorado/share/licenses/dorado/MODEL-RESOURCE-NOTICE.txt >/dev/null; \
    dorado_runtime_version="$(dorado --version 2>&1)"; \
    printf '%s\n' "${dorado_runtime_version}"; \
    test "${dorado_runtime_version}" = "2.1.2+8b8fc5d"; \
    curl --version >/dev/null; \
    dorado --help 2>&1 | grep -F "basecaller" >/dev/null; \
    dorado --help 2>&1 | grep -F "download" >/dev/null; \
    dorado basecaller --help 2>&1 | grep -F -- "--device" >/dev/null; \
    dorado download --help 2>&1 | grep -F -- "--model" >/dev/null; \
    dorado download --list-structured 2>/dev/null | grep -F "simplex_models" >/dev/null; \
    dorado smallvar --help 2>&1 | grep -F -- "--gvcf" >/dev/null; \
    dorado smallvar --help 2>&1 | grep -F -- "--hemizygous-regions" >/dev/null; \
    /opt/dorado/share/testdata/dorado-smoke.sh help; \
    /opt/dorado/share/testdata/dorado-smoke.sh model-contract; \
    /opt/dorado/share/testdata/dorado-smoke.sh trim; \
    /opt/dorado/share/testdata/dorado-smoke.sh aligner; \
    ldd /opt/dorado/bin/dorado > /tmp/dorado-ldd.txt; \
    if grep -F "not found" /tmp/dorado-ldd.txt; then exit 1; fi; \
    rm -rf /tmp/taf-dorado-* /tmp/dorado-ldd.txt

WORKDIR /root

ENV TAFFISH_ENV=TAFFISH
ENV TAFFISH_NAME=dorado
ENV PATH=/usr/local/bin:/opt/dorado/bin:${PATH}
