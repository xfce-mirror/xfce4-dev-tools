FROM ubuntu:26.04
LABEL org.opencontainers.image.authors=" Xfce Development Team"

ENV DEBIAN_FRONTEND=noninteractive

# Set up dependencies for xfce components
RUN apt-get update \
  && apt-get -y --no-install-recommends install build-essential git libglib2.0-bin python3-distutils-extra python3-dev python-gi-dev libxss-dev libxml2-utils libgtk-3-dev gtk-doc-tools libx11-dev libglib2.0-dev libwnck-3-dev intltool liburi-perl libapr1-dev libaprutil1-dev x11-xserver-utils libvte-2.91-dev dbus-x11 cmake libpcre2-dev libsoup2.4-dev libsoup-3.0-dev libtool \
  libgtksourceview-4-dev libgtk-4-dev libgtksourceview-5-dev libtag1-dev xvfb autopoint gir1.2-gstreamer-1.0 libgstreamer-gl1.0-0 gstreamer1.0-gtk3 libgstreamer-plugins-base1.0-0 libgstreamer-plugins-base1.0-dev libgstreamer1.0-0 libgstreamer1.0-dev \
  libxss-dev libindicator3-dev libayatana-indicator3-dev libxmu-dev libburn-dev libisofs-dev  libpulse-dev libkeybinder-3.0-dev libmpd-dev valac libvala-0.56-dev gobject-introspection libgirepository1.0-dev librsvg2-dev libtagc0-dev libdbusmenu-gtk3-dev libgtop2-dev libnotify-dev libxklavier-dev libxkbregistry-dev libexif-dev libgexiv2-dev libgudev-1.0-dev libupower-glib-dev libclutter-1.0-dev libsensors-dev libical-dev libjson-c-dev \
  libwayland-bin libwayland-dev libgtk-layer-shell-dev \
  libcurl4-openssl-dev libffmpegthumbnailer-dev libgsf-1-dev libpoppler-glib-dev libopenrawgnome-dev libgepub-0.7-dev libgspell-1-dev libsystemd-dev systemd-dev libpam0g-dev \
  polkitd clang-format clang clang-tools meson python3-dbus python3-pexpect python3-psutil desktop-file-utils xmlto docbook-xml cppcheck \
  libdbus-glib-1-dev libdisplay-info-dev libyaml-dev libcanberra-gtk3-dev xserver-xorg-input-libinput-dev libcolord-dev libgweather-4-dev libpolkit-gobject-1-dev libqrencode-dev libutempter-dev libxpresent-dev libxnvctrl-dev libaccountsservice-dev libasound2-dev libsndio-dev \
  rustup libdrm-dev libgbm-dev libinput-dev libpixman-1-dev libseat-dev libudev-dev libxkbcommon-dev \
  curl \
  && rm -rf /var/lib/apt/lists/*

# Set up rust build tools
ENV RUSTUP_HOME=/opt/rust/rustup
ENV PATH=/opt/rust/cargo/bin:$PATH
RUN mkdir -p $RUSTUP_HOME /opt/rust/cargo \
    && rustup toolchain install stable --profile minimal \
    && CARGO_HOME=/opt/rust/cargo cargo install --locked cargo-deny \
    && rustup toolchain uninstall stable \
    && rustup toolchain install 1.92.0 --profile minimal --component clippy --component rustfmt \
    && rustup default 1.92.0 \
    && rm -rf $RUSTUP_HOME/downloads/* $RUSTUP_HOME/tmp/* /opt/rust/cargo/registry /opt/rust/cargo/git

# Build and install the latest tag for all Xfce core libraries
RUN mkdir /git
COPY ci/build_libs.sh /git/build_libs.sh
RUN chmod a+x /git/build_libs.sh

RUN /git/build_libs.sh

# Install gettext-1.0 so rust format strings can be parsed, and the transifex CLI tool
RUN mkdir /depbuild \
    && cd /depbuild \
    && curl --output gettext-1.0.tar.xz https://ftp.gnu.org/gnu/gettext/gettext-1.0.tar.xz \
    && echo "71132a3fb71e68245b8f2ac4e9e97137d3e5c02f415636eb508ae607bc01add7  gettext-1.0.tar.xz" | sha256sum --check \
    && tar xvaf gettext-1.0.tar.xz \
    && cd gettext-1.0 \
    && ./configure --prefix=/opt/gettext-1.0 --disable-java --disable-d --disable-modula2 --enable-year2038 --without-emacs --without-included-libintl --disable-libasprintf --disable-shared --enable-static \
    && make -j install \
    && rm -rf /opt/gettext-1.0/share/{doc,info,locale,man} \
    && cd .. \
    && curl --location --output tx-linux-amd64.tar.gz "https://github.com/transifex/cli/releases/download/v1.6.17/tx-linux-amd64.tar.gz" \
    && echo "002dec5b9e71248a7e6a0808118e9da940205828d5a33ce88e04bb57a967164d  tx-linux-amd64.tar.gz" | sha256sum --check \
    && mkdir -p /usr/local/bin \
    && tar xvaf tx-linux-amd64.tar.gz -C /usr/local/bin tx \
    && chmod +x /usr/local/bin/tx \
    && cd / \
    && rm -rf /depbuild \
    && apt-get purge -y curl \
    && apt-get autopurge -y
