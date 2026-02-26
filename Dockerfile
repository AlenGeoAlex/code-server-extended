FROM lscr.io/linuxserver/code-server:latest

USER root

# -------------------------
# Base utilities + Python + Java + .NET in one layer
# -------------------------
RUN apt update && apt install -y --no-install-recommends \
    curl git wget unzip \
    build-essential \
    ca-certificates \
    software-properties-common \
    python3 python3-pip python3-venv \
    openjdk-17-jdk-headless \
    && pip3 install --no-cache-dir --break-system-packages \
       jupyter notebook ipykernel \
    && python3 -m ipykernel install --sys-prefix \
    # .NET
    && wget -q https://packages.microsoft.com/config/debian/12/packages-microsoft-prod.deb -O msprod.deb \
    && dpkg -i msprod.deb && rm msprod.deb \
    && apt update && apt install -y --no-install-recommends dotnet-sdk-8.0 \
    # C# REPL
    && dotnet tool install csharprepl --tool-path /usr/local/bin \
    # Cleanup
    && apt remove -y software-properties-common wget \
    && apt autoremove -y \
    && apt clean \
    && rm -rf \
       /var/lib/apt/lists/* \
       /tmp/* \
       /root/.dotnet/tools \
       /root/.nuget \
       /usr/share/doc \
       /usr/share/man \
       /usr/share/locale \
       /usr/lib/jvm/java-17-openjdk-amd64/lib/src.zip

# -------------------------
# Java ENV
# -------------------------
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
ENV PATH="${JAVA_HOME}/bin:${PATH}"

# -------------------------
# Node.js via NVM
# -------------------------
ENV NVM_DIR=/usr/local/nvm
ENV NODE_VERSION=lts/iron

RUN mkdir -p ${NVM_DIR} \
    && curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash \
    && . ${NVM_DIR}/nvm.sh \
    && nvm install ${NODE_VERSION} \
    && nvm alias default ${NODE_VERSION} \
    && npm install -g nodemon typescript ts-node \
    # Symlink so tools work without sourcing NVM
    && ln -sf $(nvm which default) /usr/local/bin/node \
    && ln -sf $(dirname $(nvm which default))/npm /usr/local/bin/npm \
    && ln -sf $(dirname $(nvm which default))/npx /usr/local/bin/npx \
    && ln -sf $(dirname $(nvm which default))/nodemon /usr/local/bin/nodemon \
    && ln -sf $(dirname $(nvm which default))/ts-node /usr/local/bin/ts-node \
    && ln -sf $(dirname $(nvm which default))/tsc /usr/local/bin/tsc \
    # Clean NVM cache
    && nvm cache clear \
    && rm -rf /tmp/* ${NVM_DIR}/.cache

# Make NVM available to all shells
RUN echo 'export NVM_DIR=/usr/local/nvm'                        >> /etc/bash.bashrc \
    && echo '[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"'  >> /etc/bash.bashrc \
    && echo 'export NVM_DIR=/usr/local/nvm'                     >> /etc/profile \
    && echo '[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"'  >> /etc/profile

# -------------------------
# Filesystem hardening
# -------------------------
RUN chmod -R 555 /usr /bin /lib /lib64 || true

RUN mkdir -p /home/coder/workspace \
    && chown -R 911:911 /home/coder/workspace \
    && chmod 700 /home/coder/workspace

USER abc
WORKDIR /home/coder/workspace
