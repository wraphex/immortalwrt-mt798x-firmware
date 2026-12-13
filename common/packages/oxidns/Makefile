#
# OxiDNS (prebuilt aarch64 binary from upstream releases)
#
# Core binary and WebUI assets only; routing/upstream/DNS policy is
# configured by the user through LuCI or the built-in WebUI.
#
include $(TOPDIR)/rules.mk

PKG_NAME:=oxidns
PKG_VERSION:=1.7.1
PKG_RELEASE:=1

PKG_SOURCE:=oxidns-aarch64-unknown-linux-musl.tar.gz
PKG_SOURCE_URL:=https://github.com/svenshi/oxidns/releases/download/v$(PKG_VERSION)
PKG_HASH:=2e58721f840c3a4f1b92ed953857f14a65d2e825f8072917c262f7e34e2f21bd

PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/oxidns
  SECTION:=net
  CATEGORY:=Network
  TITLE:=OxiDNS core (Rust DNS engine + WebUI assets)
  URL:=https://github.com/svenshi/oxidns
  # The upstream release only ships an aarch64 (musl) binary, so keep the package
  # unselectable on other architectures instead of packaging a foreign binary.
  DEPENDS:=+ca-bundle @aarch64
endef

define Package/oxidns/description
  Installs the OxiDNS binary, the WebUI assets and the default
  config.yaml shipped in the upstream release archive.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
	$(TAR) -xzf $(DL_DIR)/$(PKG_SOURCE) -C $(PKG_BUILD_DIR)
endef

define Build/Compile
	true
endef

define Package/oxidns/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/oxidns $(1)/usr/bin/oxidns

	$(INSTALL_DIR) $(1)/etc/oxidns
	$(INSTALL_CONF) $(PKG_BUILD_DIR)/config.yaml $(1)/etc/oxidns/config.yaml
	# upstream ships a Debian-oriented relative path (./webui inside the working
	# dir); on OpenWrt the WebUI lives in /usr/share/oxidns/webui
	$(SED) 's|^      root: "\./webui"|      root: "/usr/share/oxidns/webui"|' \
		$(1)/etc/oxidns/config.yaml

	$(INSTALL_DIR) $(1)/usr/share/oxidns/webui
	$(CP) $(PKG_BUILD_DIR)/webui/. $(1)/usr/share/oxidns/webui/

	# config and downloaded rule sets live outside /etc/config, so register them
	# with sysupgrade or every flash resets DNS policy to the packaged default
	$(INSTALL_DIR) $(1)/lib/upgrade/keep.d
	printf '/etc/oxidns/\n' > $(1)/lib/upgrade/keep.d/oxidns
endef

$(eval $(call BuildPackage,oxidns))
