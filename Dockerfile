FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
    bash fortune-mod cowsay netcat-openbsd ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --uid 10001 --create-home --shell /usr/sbin/nologin wisecow
WORKDIR /app
COPY --chown=wisecow:wisecow wisecow.sh /app/wisecow.sh
USER 10001:10001
EXPOSE 4499
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD bash -c 'echo >/dev/tcp/127.0.0.1/4499' || exit 1
CMD ["bash", "/app/wisecow.sh"]
