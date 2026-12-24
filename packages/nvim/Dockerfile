# Builds omakub-nvim and omadeb-nvim for one suite from this directory:
#   docker build --build-arg BASE_IMAGE=ubuntu:24.04 --build-arg SUITE=noble \
#     --output type=local,dest=out nvim

ARG BASE_IMAGE=debian:trixie
FROM ${BASE_IMAGE} AS build

ARG SUITE=trixie

RUN apt-get update -qq \
  && apt-get install -y --no-install-recommends \
       build-essential ca-certificates curl debhelper devscripts git jq nodejs npm unzip \
  && rm -rf /var/lib/apt/lists/*

# The parser generator LazyVim looks for while the plugins are restored.
RUN npm install -g tree-sitter-cli

# The Neovim of packages.omakasui.org, the one the products install.
RUN curl -fsSL -o /tmp/keyring.deb "https://packages.omakasui.org/omakasui-archive-keyring/${SUITE}.deb" \
  && dpkg -i /tmp/keyring.deb \
  && apt-get update -qq \
  && apt-get install -y --no-install-recommends nvim \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /build/nvim
COPY . .

# Native packages take the suite as a version suffix: X.Y.Z+<suite>.
ENV DEBFULLNAME="Luca Pattocchio" DEBEMAIL="omakasui@lucapattocchio.dev"
RUN version="$(dpkg-parsechangelog -S Version)" \
  && dch --newversion "${version}+${SUITE}" --distribution "${SUITE}" --force-distribution \
       "Build for ${SUITE}." \
  && dpkg-buildpackage -b -uc -us

FROM scratch
COPY --from=build /build/*.deb /
