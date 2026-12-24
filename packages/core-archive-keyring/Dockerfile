# Builds omakasui-core-archive-keyring for one suite from this directory:
#   docker build --build-arg BASE_IMAGE=ubuntu:24.04 --build-arg SUITE=noble \
#     --output type=local,dest=out core-archive-keyring

ARG BASE_IMAGE=debian:trixie
FROM ${BASE_IMAGE} AS build

RUN apt-get update -qq \
  && apt-get install -y --no-install-recommends build-essential debhelper devscripts gpg \
  && rm -rf /var/lib/apt/lists/*

ARG SUITE=trixie
WORKDIR /build/core-archive-keyring
COPY . .

# Native packages take the suite as a version suffix: X.Y.Z+<suite>.
ENV DEBFULLNAME="Luca Pattocchio" DEBEMAIL="omakasui@lucapattocchio.dev"
RUN version="$(dpkg-parsechangelog -S Version)" \
  && dch --newversion "${version}+${SUITE}" --distribution "${SUITE}" --force-distribution \
       "Build for ${SUITE}." \
  && dpkg-buildpackage -b -uc -us

FROM scratch
COPY --from=build /build/*.deb /
