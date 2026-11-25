# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="1106a4a1c57562ddd438c547da4c0d6dc150d624"

DESCRIPTION="Wayland protocols designed for use in wlroots (and other compositors)"
HOMEPAGE="https://gitlab.freedesktop.org/wlroots/wlr-protocols"
SRC_URI="https://gitlab.freedesktop.org/wlroots/wlr-protocols/-/archive/${COMMIT}/wlr-protocols-${COMMIT}.tar.bz2"
S="${WORKDIR}/${PN}-${COMMIT}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"

RESTRICT="test"

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" install
}
