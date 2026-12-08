# syntax=docker/dockerfile:1

ARG BASE_IMAGE=nginx/nginx-unprivileged:stable-alpine
ARG FANCYINDEX_REF=v0.6.0

# Compile ngx-fancyindex as a dynamic module
FROM ${BASE_IMAGE} AS builder

ARG FANCYINDEX_REF

USER root

RUN apk add --no-cache \
    build-base \
    curl \
    git \
    linux-headers \
    openssl-dev \
    pcre2-dev \
    zlib-dev

WORKDIR /tmp/build

RUN set -eux; \
    NGINX_VER="${NGINX_VERSION:-$(nginx -v 2>&1 | sed -n 's|.*nginx/||p')}"; \
    echo "Building ngx-fancyindex (${FANCYINDEX_REF}) for nginx ${NGINX_VER}"; \
    curl -fsSL "https://nginx.org/download/nginx-${NGINX_VER}.tar.gz" -o nginx.tar.gz; \
    tar -xzf nginx.tar.gz; \
    git clone --depth 1 --branch "${FANCYINDEX_REF}" \
        https://github.com/aperezdc/ngx-fancyindex.git ngx-fancyindex; \
    cd "nginx-${NGINX_VER}"; \
    ./configure --with-compat --add-dynamic-module=../ngx-fancyindex; \
    make -j"$(nproc)" modules; \
    strip objs/ngx_http_fancyindex_module.so; \
    cp objs/ngx_http_fancyindex_module.so /tmp/ngx_http_fancyindex_module.so

FROM ${BASE_IMAGE}

ARG BASE_IMAGE=nginx/nginx-unprivileged:stable-alpine
ARG BASE_DIGEST=unknown
ARG FANCYINDEX_REF=v0.6.0

LABEL org.opencontainers.image.title="nginx-unprivileged-fancyindex" \
      org.opencontainers.image.description="Official nginx/nginx-unprivileged:stable-alpine with ngx-fancyindex compiled for linux/arm64" \
      org.opencontainers.image.base.name="${BASE_IMAGE}" \
      org.opencontainers.image.base.digest="${BASE_DIGEST}" \
      dev.fancyindex.ref="${FANCYINDEX_REF}"

USER root

COPY --from=builder \
    /tmp/ngx_http_fancyindex_module.so \
    /usr/lib/nginx/modules/ngx_http_fancyindex_module.so

RUN set -eux; \
    chmod 644 /usr/lib/nginx/modules/ngx_http_fancyindex_module.so; \
    if ! grep -q 'ngx_http_fancyindex_module.so' /etc/nginx/nginx.conf; then \
        sed -i '1i load_module /usr/lib/nginx/modules/ngx_http_fancyindex_module.so;' /etc/nginx/nginx.conf; \
    fi

USER 101

# Final verification
RUN nginx -t
