# rcssserver-docker

Imagem Docker do [rcssserver](https://github.com/rcsoccersim/rcssserver), o servidor da RoboCup Soccer Simulation 2D. Ela permite rodar o servidor sem compilá-lo na sua máquina.

- Versão do servidor: **19.0.0**, compilada a partir do tarball oficial da release, com checksum verificado.
- Base: Ubuntu 24.04. Compilação em multi-stage: a imagem final leva só os binários e a `zlib`.
- Roda como usuário sem privilégios (`ubuntu`, uid 1000).

## Imagem pronta

A cada push na `main`, o GitHub Actions publica a imagem no GitHub Container Registry:

```bash
docker pull ghcr.io/erufes/rcssserver          # última versão
docker pull ghcr.io/erufes/rcssserver:19.0.0   # versão específica do servidor
docker tag ghcr.io/erufes/rcssserver erus/rcssserver   # nome usado nos exemplos abaixo
```

## Build local

```bash
docker build -t erus/rcssserver .
```

Para outra versão do servidor:

```bash
docker build -t erus/rcssserver:<versão> \
  --build-arg RCSSSERVER_VERSION=<versão> \
  --build-arg RCSSSERVER_SHA256=<sha256 do tarball> .
```

## Uso

```bash
mkdir -p logs
docker run --rm -it -p 6000-6002:6000-6002/udp -v ./logs:/logs:z erus/rcssserver
```

| Porta    | Uso                                   |
|----------|---------------------------------------|
| 6000/udp | jogadores e monitor (`rcssmonitor`)   |
| 6001/udp | treinador offline (trainer)           |
| 6002/udp | técnico online (coach)                |

Com as portas publicadas, times e monitor rodando no host conectam em `localhost`, como se o servidor estivesse instalado na máquina.

Os logs da partida (`.rcg` e `.rcl`) são gravados em `./logs`. O `:z` no volume é necessário em sistemas com SELinux, como o Fedora.

### Parâmetros do servidor

Argumentos depois do nome da imagem são repassados ao `rcssserver`:

```bash
# começa a partida sozinho quando os times conectarem (sem precisar do monitor)
docker run --rm -it -p 6000-6002:6000-6002/udp -v ./logs:/logs:z erus/rcssserver \
  server::auto_mode=true

# modo síncrono (simulação mais rápida, útil para testes)
docker run ... erus/rcssserver server::synch_mode=true

# usar um arquivo de configuração próprio
docker run ... -v ./server.conf:/config/server.conf:ro,z erus/rcssserver \
  include=/config/server.conf
```

Para ver todas as opções: `docker run --rm erus/rcssserver server::help`.

### Healthcheck

A imagem fica `healthy` quando a porta 6000/udp está aberta. Útil para scripts que precisam esperar o servidor antes de subir os times:

```bash
docker inspect -f '{{.State.Health.Status}}' <container>
```
