FROM debian:stable-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
  git fcgiwrap ca-certificates tini \
  && rm -rf /var/lib/apt/lists/*

RUN test -x /usr/lib/git-core/git-http-backend

ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["/bin/sh", "-c", \
  "umask 002 && \
  mkdir -p /var/run/fcgi && \
  rm -f /var/run/fcgi/fcgiwrap.sock && \
  /usr/sbin/fcgiwrap -c ${FCGI_CHILDREN:-16} -s unix:/var/run/fcgi/fcgiwrap.sock"]
