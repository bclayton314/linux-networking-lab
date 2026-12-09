
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    iproute2 \
    iputils-ping \
    dnsutils \
    curl \
    wget \
    traceroute \
    tcpdump \
    netcat-openbsd \
    procps \
    python3 \
    nftables \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /lab

CMD ["sleep", "infinity"]
