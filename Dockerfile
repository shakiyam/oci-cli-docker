# Oracle Linux 9 publishes no point-release tags, so the floating tag is used and there is no pinned version for check_for_image_updates to compare
FROM ghcr.io/oracle/oraclelinux:9-slim
# Upgrade Oracle Linux packages so security fixes land before the base image is rebuilt with them
# hadolint ignore=DL3041
RUN microdnf -y upgrade \
  && microdnf -y install jq python3.12 python3.12-pip \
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
# Only CI passes BUILD_DATE; local builds leave it empty so an unchanged build keeps its image ID
ARG BUILD_DATE
LABEL org.opencontainers.image.revision=$SOURCE_COMMIT \
  org.opencontainers.image.created=$BUILD_DATE
# nobody:nogroup
USER 65534:65534
