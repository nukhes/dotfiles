.PHONY: install link build sys

PREFIX = $(HOME)/.local
CONF = $(HOME)/.config
SRC = dwm st dmenu slstatus
DIRS = sh x11
FILES = user-dirs.dirs user-dirs.conf

install: link build

link:
	mkdir -p "$(CONF)" "$(PREFIX)/bin" "$(HOME)/.local/state/sh" "$(HOME)/.local/state/less" "$(HOME)/src" "$(HOME)/tmp" "$(HOME)/var"
	ln -sf "$(CURDIR)/profile" "$(HOME)/.profile"
	@for d in $(DIRS); do \
		[ -d "$(CURDIR)/$$d" ] || continue; \
		rm -rf "$(CONF)/$$d" && ln -s "$(CURDIR)/$$d" "$(CONF)/$$d" || exit 1; \
	done
	@for f in $(FILES); do \
		[ -f "$(CURDIR)/$$f" ] || continue; \
		ln -sf "$(CURDIR)/$$f" "$(CONF)/$$f" || exit 1; \
	done
	@for f in "$(CURDIR)"/bin/*; do \
		[ -f "$$f" ] || continue; \
		chmod +x "$$f" && ln -sf "$$f" "$(PREFIX)/bin/$${f##*/}" || exit 1; \
	done
	find "$(CONF)" "$(PREFIX)/bin" -type l ! -exec test -e {} \; -exec rm -f {} +

build:
	@for t in $(SRC); do \
		[ -d "$(CURDIR)/$$t" ] || continue; \
		$(MAKE) -C "$(CURDIR)/$$t" PREFIX="$(PREFIX)" clean install || exit 1; \
	done

sys:
	@[ "$$(id -u)" -eq 0 ] || { printf 'run as root: doas make sys\n' >&2; exit 1; }
	sed -i 's|^#[[:space:]]*\(.*/community\)|\1|' /etc/apk/repositories
	apk update
	@pkgs=$$(sed 's/#.*//; /^[[:space:]]*$$/d' "$(CURDIR)/pkgs.alpine"); \
	if [ -n "$$pkgs" ]; then apk add $$pkgs; fi
	setup-devd udev
	@u="$${DOAS_USER:-$$SUDO_USER}"; \
	if [ -n "$$u" ] && [ "$$u" != "root" ]; then \
		for g in wheel video audio input netdev bluetooth; do \
			addgroup "$$u" "$$g" 2>/dev/null || true; \
		done; \
	fi
	@for s in dbus acpid bluetooth tailscale; do \
		rc-update add "$$s" default || exit 1; \
		rc-service "$$s" start || true; \
	done
