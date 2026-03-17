# Build arguments for MATLAB version
ARG MATLAB_VERSION=r2025b
ARG MCR_SUFFIX=2025b
ARG STRATFINDER_VERSION=unknown

FROM containers.mathworks.com/matlab-runtime:${MATLAB_VERSION}

# Redeclare ARGs after FROM to use them in subsequent stages
ARG MATLAB_VERSION=r2025b
ARG MCR_SUFFIX=2025b
ARG STRATFINDER_VERSION=unknown

# OpenContainer image metadata labels
LABEL org.opencontainers.image.title="STRATfinder" \
      org.opencontainers.image.version="${STRATFINDER_VERSION}" \
      org.opencontainers.image.description="STRATfinder: Automated Mixed Layer Height (MLH) and Atmospheric Boundary Layer Height (ABLH) detection from lidar measurements" \
      org.opencontainers.image.vendor="Institut Pierre Simon Laplace (IPSL)" \
      org.opencontainers.image.authors="Jonas Kittner <jonas.kittner@rub.de>" \
      org.opencontainers.image.url="https://gitlab.in2p3.fr/ipsl/sirta/mld/stratfinder/stratfinder" \
      org.opencontainers.image.documentation="https://gitlab.in2p3.fr/ipsl/sirta/mld/stratfinder/stratfinder" \
      org.opencontainers.image.source="https://gitlab.in2p3.fr/ipsl/sirta/mld/stratfinder/stratfinder" \
      org.opencontainers.image.licenses="GPL-3.0" \
      org.opencontainers.image.base.name="containers.mathworks.com/matlab-runtime:${MATLAB_VERSION}" \
      org.opencontainers.image.revision="master"

# Additional metadata
LABEL science.openapplications="Atmospheric Science - Boundary Layer Detection" \
      maintainer="Jonas Kittner <jonas.kittner@rub.de>" \
      description="STRATfinder is an automated algorithm for detecting Mixed Layer Height (MLH) and Atmospheric Boundary Layer Height (ABLH) from lidar ceilometer backscatter data. It implements a graph-based pathfinding approach with high temporal resolution (1 minute). Support for CHM15k and CL61 instruments." \
      software.author="Simone Kotthaus (Institut Pierre Simon Laplace)" \
      reference="Kotthaus et al. (2020): STRATfinder: a convective boundary layer algorithm tracking mixed layer height and clouds" \
      funding="MeteoSwiss, ACTRIS, ICOS, E-PROFILE programs"

# Set environment variables
ENV AGREE_TO_MATLAB_RUNTIME_LICENSE=yes \
    MCR_INHIBIT_CTF_LOCK=1 \
    MCRROOT=/opt/matlabruntime/R${MCR_SUFFIX} \
    # this needs to be writable to unprivileged users
    MCR_CACHE_ROOT=/tmp/mcr_cache

# Copy the entire STRATfinder project
COPY ./stratfinder /app/

# Copy license files for compliance
COPY ./licenses/ /app/licenses/

# Copy the entrypoint wrapper script
COPY ./entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# now replace the repo's binary with the one built for MATLAB version
COPY ./bin/STRATfinder_${MATLAB_VERSION} /app/STRATfinder

# Set the entrypoint to the wrapper script
ENTRYPOINT ["/entrypoint.sh"]
