FROM lscr.io/linuxserver/code-server:latest

# -------------------------------------------------
# Install languages as root (build time only)
# -------------------------------------------------
USER root

# Base utilities
RUN apt update && apt install -y \
    curl git wget unzip \
    build-essential \
    ca-certificates \
    software-properties-common \
    && apt clean

# -------------------------
# Python + Jupyter
# -------------------------
RUN apt install -y python3 python3-pip python3-venv \
    && pip3 install --no-cache-dir --break-system-packages \
       jupyter \
       notebook \
       ipykernel \
    && python3 -m ipykernel install --sys-prefix

# -------------------------
# Java (OpenJDK 17 LTS)
# jshell REPL is built-in — no extra install needed
# -------------------------
RUN apt install -y openjdk-17-jdk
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
    && npm install -g nodemon typescript ts-node

# Fix PATH for Node — resolve symlink at build time
RUN NODE_BIN=$(. ${NVM_DIR}/nvm.sh && nvm which default | xargs dirname) \
    && echo "export PATH=${NODE_BIN}:\$PATH" >> /etc/profile.d/nvm.sh \
    && ln -sf $(. ${NVM_DIR}/nvm.sh && nvm which default) /usr/local/bin/node \
    && ln -sf $(dirname $(. ${NVM_DIR}/nvm.sh && nvm which default))/npm /usr/local/bin/npm \
    && ln -sf $(dirname $(. ${NVM_DIR}/nvm.sh && nvm which default))/npx /usr/local/bin/npx

# -------------------------
# .NET SDK (C#)
# -------------------------
RUN wget https://packages.microsoft.com/config/debian/12/packages-microsoft-prod.deb -O msprod.deb \
    && dpkg -i msprod.deb \
    && rm msprod.deb

RUN apt update && apt install -y dotnet-sdk-8.0

# -------------------------
# C# REPL (csharprepl) — must be BEFORE filesystem hardening
# -------------------------
RUN dotnet tool install -g csharprepl --tool-path /usr/local/bin

# -------------------------
# Filesystem hardening
# -------------------------
RUN chmod -R 555 /usr /bin /lib /lib64 || true

RUN mkdir -p /home/coder/workspace \
    && chown -R abc:abc /home/coder/workspace \
    && chmod 700 /home/coder/workspace

USER abc
WORKDIR /home/coder/workspace
