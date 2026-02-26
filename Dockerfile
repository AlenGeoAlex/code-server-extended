FROM lscr.io/linuxserver/code-server:latest

USER root

# -------------------------
# Base utilities + Python + Java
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
    && apt remove -y software-properties-common \
    && apt autoremove -y \
    && apt clean \
    && rm -rf \
       /var/lib/apt/lists/* \
       /tmp/* \
       /usr/share/doc \
       /usr/share/man \
       /usr/share/locale

# -------------------------
# Java ENV
# -------------------------
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
ENV PATH="${JAVA_HOME}/bin:${PATH}"

# -------------------------
# .NET SDK
# -------------------------
RUN wget -q https://packages.microsoft.com/config/debian/12/packages-microsoft-prod.deb -O msprod.deb \
    && dpkg -i msprod.deb && rm msprod.deb \
    && apt update && apt install -y --no-install-recommends dotnet-sdk-8.0 \
    && apt clean \
    && rm -rf /var/lib/apt/lists/*

# -------------------------
# C# REPL — use global install into controlled HOME
# csharprepl has a bug with --tool-path on SDK 8+
# -------------------------
ENV DOTNET_TOOLS=/usr/local/dotnet-tools
ENV PATH="${DOTNET_TOOLS}:${PATH}"
ENV DOTNET_CLI_TELEMETRY_OPTOUT=1

RUN DOTNET_TOOLS_HOME=/tmp/dotnet-home \
    && mkdir -p $DOTNET_TOOLS_HOME \
    && HOME=$DOTNET_TOOLS_HOME dotnet tool install -g csharprepl \
    && mkdir -p ${DOTNET_TOOLS} \
    && cp -r $DOTNET_TOOLS_HOME/.dotnet/tools/. ${DOTNET_TOOLS}/ \
    && rm -rf $DOTNET_TOOLS_HOME /tmp/* \
    && rm -rf /usr/share/doc /usr/share/man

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
    && nvm cache clear \
    && rm -rf /tmp/* ${NVM_DIR}/.cache

# Make NVM available to all shells + symlinks
RUN echo 'export NVM_DIR=/usr/local/nvm'                        >> /etc/bash.bashrc \
    && echo '[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"'  >> /etc/bash.bashrc \
    && echo 'export NVM_DIR=/usr/local/nvm'                     >> /etc/profile \
    && echo '[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"'  >> /etc/profile \
    && . ${NVM_DIR}/nvm.sh \
    && ln -sf $(nvm which default) /usr/local/bin/node \
    && ln -sf $(dirname $(nvm which default))/npm /usr/local/bin/npm \
    && ln -sf $(dirname $(nvm which default))/npx /usr/local/bin/npx \
    && ln -sf $(dirname $(nvm which default))/nodemon /usr/local/bin/nodemon \
    && ln -sf $(dirname $(nvm which default))/ts-node /usr/local/bin/ts-node \
    && ln -sf $(dirname $(nvm which default))/tsc /usr/local/bin/tsc

# -------------------------
# Filesystem hardening
# -------------------------
RUN chmod -R 555 /usr /bin /lib /lib64 || true

RUN mkdir -p /home/coder/workspace \
    && chown -R 911:911 /home/coder/workspace \
    && chmod 700 /home/coder/workspace

USER abc
WORKDIR /home/coder/workspace
