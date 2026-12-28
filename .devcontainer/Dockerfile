FROM ubuntu:24.04

ARG FLUTTER_VERSION=3.50.4
ARG FLUTTER_SHA256=42e2c5ae1fb14b1653570b17d5f7b30d11cc3fb412d03e695ef8150bb8abf468
ARG USERNAME=dev
ARG USER_UID=1000
ARG USER_GID=1000

ENV DEBIAN_FRONTEND=noninteractive
ENV FLUTTER_HOME=/opt/flutter
ENV ANDROID_HOME=/opt/android-sdk
ENV ANDROID_SDK_ROOT=/opt/android-sdk
ENV JAVA_HOME=/usr/lib/jvm/java-21
ENV PUB_CACHE=/home/${USERNAME}/.pub-cache
ENV GRADLE_USER_HOME=/home/${USERNAME}/.gradle
ENV PATH="${FLUTTER_HOME}/bin:${FLUTTER_HOME}/bin/cache/dart-sdk/bin:${ANDROID_HOME}/cmdline-tools/latest/bin:${ANDROID_HOME}/platform-tools:${PATH}"

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        git \
        unzip \
        xz-utils \
        zip \
        bash \
        sudo \
        build-essential \
        clang \
        cmake \
        ninja-build \
        pkg-config \
        libgtk-3-dev \
        liblzma-dev \
        libsqlite3-dev \
        libglu1-mesa \
        openjdk-21-jdk-headless \
    && ln -s /usr/lib/jvm/java-21-openjdk-* /usr/lib/jvm/java-21 \
    && rm -rf /var/lib/apt/lists/*

# Ubuntu 24.04 ships with default user/group `ubuntu` at UID/GID 1000.
RUN if id -u ubuntu >/dev/null 2>&1; then userdel -r ubuntu; fi \
    && if getent group ubuntu >/dev/null 2>&1; then groupdel ubuntu; fi \
    && groupadd --gid "${USER_GID}" "${USERNAME}" \
    && useradd --uid "${USER_UID}" --gid "${USER_GID}" --create-home --shell /bin/bash "${USERNAME}" \
    && echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/${USERNAME}" \
    && chmod 0440 "/etc/sudoers.d/${USERNAME}"

# Install official Flutter SDK with SHA-256 verification.
RUN curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" -o /tmp/flutter.tar.xz \
    && echo "${FLUTTER_SHA256}  /tmp/flutter.tar.xz" | sha256sum -c - \
    && tar -xf /tmp/flutter.tar.xz -C /opt \
    && rm -f /tmp/flutter.tar.xz

# Install Android Command-line Tools in the exact layout expected by sdkmanager.
RUN mkdir -p "${ANDROID_HOME}/cmdline-tools" \
    && curl -fsSL "https://dl.google.com/android/repository/commandlinetools-linux_latest.zip" -o /tmp/cmdline-tools.zip \
    && unzip -q /tmp/cmdline-tools.zip -d /tmp/cmdline-tools-extract \
    && mv /tmp/cmdline-tools-extract/cmdline-tools "${ANDROID_HOME}/cmdline-tools/latest" \
    && rm -rf /tmp/cmdline-tools.zip /tmp/cmdline-tools-extract \
    && yes | sdkmanager --licenses >/dev/null || true \
    && sdkmanager --install "platform-tools" "platforms;android-35" "build-tools;35.0.0" \
    && (sdkmanager --install "platforms;android-36" "build-tools;36.0.0" || echo "Android 36 packages unavailable; continuing with Android 35.")

RUN mkdir -p "${PUB_CACHE}" "${GRADLE_USER_HOME}" /workspace \
    && chown -R "${USERNAME}:${USERNAME}" "${FLUTTER_HOME}" "${ANDROID_HOME}" "/home/${USERNAME}" /workspace

USER ${USERNAME}

RUN git config --global --add safe.directory /opt/flutter \
    && git config --global --add safe.directory /workspace \
    && flutter config --enable-linux-desktop --no-analytics --jdk-dir="${JAVA_HOME}" \
    && flutter precache --linux --android

WORKDIR /workspace
