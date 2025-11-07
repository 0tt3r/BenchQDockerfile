FROM mambaorg/micromamba:1.5

SHELL ["/bin/bash", "-o", "pipefail", "-lc"]
ARG MAMBA_DOCKERFILE_ACTIVATE=1
USER root
########################
# OS base dependencies #
########################
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        git curl ca-certificates build-essential pkg-config tini && \
    rm -rf /var/lib/apt/lists/*


ENV JULIA_VERSION=1.9.4



#############################
# Python 3.11 environment   #
#############################
RUN cat >/tmp/environment.yml <<'YAML'
name: py311
channels: [conda-forge]
dependencies:
- python=3.11
- pip
- numpy
- pandas
- scipy
- ipython
- jupyterlab
YAML
RUN micromamba env create -f /tmp/environment.yml && micromamba clean -a -y
ENV PATH=/opt/conda/envs/py311/bin:$PATH
ENV CONDA_DEFAULT_ENV=py311

#################
# Julia 1.9.x   #
#################
RUN curl -fsSL https://install.julialang.org | sh -s -- -y
ENV PATH=/root/.juliaup/bin:$PATH
RUN juliaup add ${JULIA_VERSION} && juliaup default ${JULIA_VERSION}

# Force juliapkg to use this Julia (prevents auto-install of 1.12)
ENV PYTHON_JULIAPKG_EXE=/root/.juliaup/bin/julia

ENV SRC_DIR=/opt/src

RUN mkdir -p "$SRC_DIR"


ARG PY_REPO_1=https://github.com/isi-usc-edu/pyLIQTR.git
ARG PY_REPO_1_REF=main
ARG PY_REPO_2=https://github.com/zapatacomputing/benchq.git
ARG PY_REPO_2_REF=main

# Clone + editable install (Python repo 1)
RUN git clone ${PY_REPO_1} ${SRC_DIR}/pyLIQTR && \
cd ${SRC_DIR}/pyLIQTR && git checkout ${PY_REPO_1_REF} && \
/opt/conda/envs/py311/bin/python -m pip install --no-cache-dir -e .


# Clone + editable install (Python repo 2)
RUN git clone ${PY_REPO_2} ${SRC_DIR}/benchq && \
cd ${SRC_DIR}/benchq && git checkout ${PY_REPO_2_REF} && \
/opt/conda/envs/py311/bin/python -m pip install --no-cache-dir -e .

#Run ex1 to get julia to install a bunch of dependencies
RUN cd ${SRC_DIR}/benchq/examples && \
  /opt/conda/envs/py311/bin/python ex_1_from_qasm.py


########################
# Defaults
########################
ENV APP_DIR=/opt/app
RUN mkdir -p "$SRC_DIR"
WORKDIR ${APP_DIR}

ENTRYPOINT ["/usr/bin/tini","--"]
CMD ["bash"]
