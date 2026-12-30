include $(TOPDIR)/rules.mk

PKG_NAME:=zx7981pd-dashboard
PKG_VERSION:=1.0.0
PKG_RELEASE:=1
PKG_ARCH:=all

include $(INCLUDE_DIR)/package.mk

define Package/zx7981pd-dashboard
  SECTION:=luci
  CATEGORY:=LuCI
  SUBMENU:=3. Applications
  TITLE:=ZX7981PD 5G Dashboard & Ping Watchdog
  DEPENDS:=+ucode +ucode-mod-fs +uhttpd +jsonfilter
  PKGARCH:=all
endef

define Package/zx7981pd-dashboard/description
  5G Dashboard for ZX7981PD (Fibocom FM350-GL) with live signal/CA monitoring,
  accurate ICMP ping, unified Wi-Fi 2.4G/5G & MAC block manager, SMS, TTL,
  AT+ terminal, QModem IMEI changer, and Ping Watchdog auto-reboot daemon.
endef

define Package/zx7981pd-dashboard/conffiles
/etc/dashboard-theme.json
/etc/dash-watchdog.json
endef

define Build/Compile
endef

define Package/zx7981pd-dashboard/install
	$(INSTALL_DIR) $(1)/www/dashboard
	$(INSTALL_DATA) ./files/www/dashboard/index.html $(1)/www/dashboard/index.html

	$(INSTALL_DIR) $(1)/www/cgi-bin
	$(INSTALL_BIN) ./files/www/cgi-bin/dashboard-api $(1)/www/cgi-bin/dashboard-api

	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) ./files/usr/bin/dash-watchdog.sh $(1)/usr/bin/dash-watchdog.sh

	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/etc/init.d/dash-watchdog $(1)/etc/init.d/dash-watchdog

	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/etc/uci-defaults/99-zx7981pd-dashboard $(1)/etc/uci-defaults/99-zx7981pd-dashboard

	$(INSTALL_DIR) $(1)/etc
	$(INSTALL_DATA) ./files/etc/dashboard-theme.json $(1)/etc/dashboard-theme.json
	$(INSTALL_DATA) ./files/etc/dash-watchdog.json $(1)/etc/dash-watchdog.json
endef

define Package/zx7981pd-dashboard/postinst
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] || {
	/etc/uci-defaults/99-zx7981pd-dashboard >/dev/null 2>&1
	/etc/init.d/dash-watchdog restart >/dev/null 2>&1
}
exit 0
endef

define Package/zx7981pd-dashboard/prerm
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] || {
	/etc/init.d/dash-watchdog stop >/dev/null 2>&1
	/etc/init.d/dash-watchdog disable >/dev/null 2>&1
	[ -f /www/index.html.luci.bak ] && mv /www/index.html.luci.bak /www/index.html 2>/dev/null
}
exit 0
endef

$(eval $(call BuildPackage,zx7981pd-dashboard))
