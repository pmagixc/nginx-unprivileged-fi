# nginx-unprivileged-fi

A `linux/arm64` docker image built from the official [`nginx/nginx-unprivileged:stable-alpine`](https://hub.docker.com/r/nginx/nginx-unprivileged) image with [`aperezdc/ngx-fancyindex`](https://github.com/aperezdc/ngx-fancyindex)


## Features

- Same as original nginx-unprivileged but with fancyindex


## Notes

- It cannot listen on ports that are restricted (for example below 1024)