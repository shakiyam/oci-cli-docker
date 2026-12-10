# Oracle Linux 9 publishes no point-release tags, so the floating tag is used and there is no pinned version for check_for_image_updates to compare
FROM ghcr.io/oracle/oraclelinux:9-slim
# TODO: Remove the libzstd upgrade once the base image includes libzstd >= 1.5.5-1.el9_9.1 (CVE-2026-124851)
# hadolint ignore=DL3041
RUN microdnf -y install jq python3.12 python3.12-pip \
  && microdnf -y upgrade libzstd \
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
