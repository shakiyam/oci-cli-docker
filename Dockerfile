# Oracle Linux 9 publishes no point-release tags, so the floating tag is used and there is no pinned version for check_for_image_updates to compare
FROM ghcr.io/oracle/oraclelinux:9-slim
# TODO: Remove the libzstd upgrade once the base image includes libzstd >= 1.5.5-1.el9_9.1 (CVE-2026-124851)
# TODO: Remove the openssl-libs upgrade once the base image includes openssl-libs >= 3.5.10-1.0.1.el9_9 (CVE-2026-35190, CVE-2026-84785, CVE-2026-84786, CVE-2026-88822, CVE-2026-88823, CVE-2026-95690, CVE-2026-95691, CVE-2026-95692, CVE-2026-107493, CVE-2026-107494, CVE-2026-107496, CVE-2026-121482 and CVE-2026-124709)
# hadolint ignore=DL3041
RUN microdnf -y install jq python3.12 python3.12-pip \
  && microdnf -y upgrade libzstd openssl-libs \
  && microdnf clean all \
  && rm -rf /var/cache
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]
COPY requirements.txt /requirements.txt
# hadolint ignore=DL3013
RUN python3.12 -m pip install --no-cache-dir --upgrade pip \
  && python3.12 -m pip install --no-cache-dir -r /requirements.txt
ARG SOURCE_COMMIT
LABEL org.opencontainers.image.revision=$SOURCE_COMMIT
# nobody:nogroup
USER 65534:65534
