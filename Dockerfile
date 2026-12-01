# PresenceAI (Android, Kotlin + Jetpack Compose): build-only image.
# An Android app has no server to run, so this image builds the debug APK; a separate `unit-tests` target runs the unit tests.
# Run the tests with:  docker build --target unit-tests .
# Get the APK with:  docker build --target apk --output type=local,dest=build-out .
FROM eclipse-temurin:17-jdk-jammy@sha256:96ac8197b2cbc2bb0f9fbcbf91dbb0015f43b3c76a1cb351892da12e7bb91bed AS build

ENV ANDROID_HOME=/opt/android-sdk \
    ANDROID_SDK_ROOT=/opt/android-sdk \
    GRADLE_USER_HOME=/home/builder/.gradle \
    JAVA_TOOL_OPTIONS=-Djava.net.preferIPv4Stack=true
ENV PATH=$PATH:/opt/android-sdk/cmdline-tools/latest/bin

# The Temurin image already has curl and the JDK's `jar` tool (used below instead of unzip),
# so no apt step is needed.
RUN useradd --uid 10001 --create-home --shell /usr/sbin/nologin builder \
    && mkdir -p /opt/android-sdk /project \
    && chown -R builder:builder /opt/android-sdk /project

USER builder

# Android command-line tools, verified by checksum
RUN curl -fsSL -o /tmp/cmdline-tools.zip https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip \
    && echo "2d2d50857e4eb553af5a6dc3ad507a17adf43d115264b1afc116f95c92e5e258  /tmp/cmdline-tools.zip" | sha256sum -c - \
    && mkdir /tmp/ct \
    && (cd /tmp/ct && jar xf /tmp/cmdline-tools.zip) \
    && chmod -R +x /tmp/ct/cmdline-tools/bin \
    && mkdir -p /opt/android-sdk/cmdline-tools \
    && mv /tmp/ct/cmdline-tools /opt/android-sdk/cmdline-tools/latest \
    && rm -rf /tmp/cmdline-tools.zip /tmp/ct

# SDK pieces the project needs (compileSdk 36)
RUN yes | sdkmanager --licenses > /dev/null \
    && sdkmanager "platforms;android-36" "build-tools;36.0.0"

WORKDIR /project
COPY --chown=builder:builder . .
# A Windows checkout may have turned the wrapper script into CRLF; make sure it runs here.
# The wrapper's own Java downloader can time out on slow or IPv6-broken networks, so fetch the Gradle
# distribution with curl, verify its published checksum, and point the wrapper at the local file
# (for this build only; the repository's wrapper properties are not changed).
RUN curl -fsSL -o /tmp/gradle-8.13-bin.zip https://services.gradle.org/distributions/gradle-8.13-bin.zip \
    && echo "20f1b1176237254a6fc204d8434196fa11a4cfb387567519c61556e8710aed78  /tmp/gradle-8.13-bin.zip" | sha256sum -c - \
    && sed -i 's/\r$//' gradlew && chmod +x gradlew \
    && sed -i 's#^distributionUrl=.*#distributionUrl=file\\:///tmp/gradle-8.13-bin.zip#' gradle/wrapper/gradle-wrapper.properties \
    && ./gradlew --no-daemon assembleDebug

# Unit tests are a separate stage so that their result is reported without blocking the APK build.
# As committed, 3 of 68 tests (BanditStoreSerdeTest) fail.
FROM build AS unit-tests
RUN ./gradlew --no-daemon testDebugUnitTest


FROM scratch AS apk
COPY --from=build /project/app/build/outputs/apk/debug/app-debug.apk /presenceai-debug.apk
