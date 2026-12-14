FROM rust:bookworm AS builder
# The official Rust image already includes libssl-dev via buildpack-deps.
WORKDIR /home/rust/src
COPY . .
ARG FEATURES
ARG VERSION
# RHOLE_VERSION overrides the version string reported by `rhole --version`.
# It mirrors `git describe --tags` output, which is not valid semver and is
# therefore not something vergen can produce on its own.
ENV RHOLE_VERSION=${VERSION}
RUN cargo build --locked --release --features ${FEATURES:-default}
RUN mkdir -p build-out/
RUN cp target/release/rhole build-out/rhole


FROM gcr.io/distroless/cc-debian12
WORKDIR /app
ARG VERSION
ARG BUILD_DATE
LABEL org.opencontainers.image.title="rhole" \
      org.opencontainers.image.description="A reverse proxy for NAT traversal" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.revision="${VERSION}" \
      org.opencontainers.image.created="${BUILD_DATE}"
COPY --from=builder /home/rust/src/build-out/rhole .
USER 1000:1000
ENTRYPOINT ["./rhole"]
