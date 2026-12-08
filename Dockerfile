# Imagem do rcssserver (servidor da RoboCup Soccer Simulation 2D).
#
# Build:  docker build -t erus/rcssserver .
# Uso:    docker run --rm --network host -v ./logs:/logs:z erus/rcssserver
#         (não use -p: o servidor troca de porta por cliente e o NAT do Docker quebra isso)
#
# Qualquer argumento extra vira parâmetro do servidor, por exemplo:
#   docker run ... erus/rcssserver server::auto_mode=true server::synch_mode=true

ARG UBUNTU_VERSION=24.04

#------------------------------------------------------
# build
#------------------------------------------------------
FROM ubuntu:${UBUNTU_VERSION} AS build

ARG RCSSSERVER_VERSION=19.0.0
ARG RCSSSERVER_SHA256=08abeef0bf94816a9886647fd578da0dc58d40b08bb6a27ed85cddc2acce2aea

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        build-essential cmake bison flex libfl-dev libboost-system-dev zlib1g-dev \
        ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
RUN curl -fsSL -o rcssserver.tar.gz \
        "https://github.com/rcsoccersim/rcssserver/releases/download/rcssserver-${RCSSSERVER_VERSION}/rcssserver-${RCSSSERVER_VERSION}.tar.gz" \
    && echo "${RCSSSERVER_SHA256}  rcssserver.tar.gz" | sha256sum -c - \
    && tar xzf rcssserver.tar.gz --strip-components=1 \
    && cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/opt/rcssserver \
    && cmake --build build -j"$(nproc)" \
    && cmake --install build

#------------------------------------------------------
# runtime
#------------------------------------------------------
FROM ubuntu:${UBUNTU_VERSION}

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends zlib1g \
    && rm -rf /var/lib/apt/lists/*

COPY --from=build /opt/rcssserver /opt/rcssserver
ENV PATH=/opt/rcssserver/bin:$PATH \
    LD_LIBRARY_PATH=/opt/rcssserver/lib

# O usuário "ubuntu" (uid 1000) já existe na imagem base. Rodar com ele faz
# os logs montados em /logs pertencerem ao seu usuário no host.
RUN mkdir -p /logs && chown ubuntu:ubuntu /logs
USER ubuntu
# O rcssserver 19 não expande "~" e cria a pasta "~/.rcssserver" (literal)
# no diretório atual; rodando a partir da home ela fica fora de /logs.
WORKDIR /home/ubuntu
VOLUME /logs

# 6000: jogadores e monitor | 6001: treinador offline (trainer) | 6002: técnico online
EXPOSE 6000/udp 6001/udp 6002/udp

# Pronto quando a porta 6000/udp (0x1770) estiver aberta.
HEALTHCHECK --interval=5s --timeout=1s --start-period=10s --start-interval=1s --retries=3 \
    CMD grep -qi ':1770 ' /proc/net/udp /proc/net/udp6

ENTRYPOINT ["rcssserver", "server::game_log_dir=/logs", "server::text_log_dir=/logs", "server::keepaway_log_dir=/logs"]
CMD []
