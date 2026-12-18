# Copyright 2023-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )
inherit edob meson-multilib python-single-r1 toolchain-funcs xdg

DESCRIPTION="Overlay for monitoring FPS, temperatures, CPU/GPU load and more"
HOMEPAGE="https://github.com/flightlessmango/MangoHud"

if [[ "${PV}" == "9999" ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/flightlessmango/MangoHud"
else
	MY_PV="${PV/_r/-r}"
	SRC_URI="https://github.com/flightlessmango/MangoHud/releases/download/v${MY_PV}/MangoHud-v${MY_PV}-Source.tar.xz"
	S="${WORKDIR}/MangoHud-${MY_PV}"

	# dont keyword release candidates
	if ! [[ ${PV} =~ _rc ]]; then
		KEYWORDS="~amd64"
	fi
fi

LICENSE="MIT"
SLOT="0"

IUSE="dbus fex mangoapp mangohud-next plots server wayland +X"

REQUIRED_USE="
	|| ( wayland X )
	mangoapp? ( X )
	${PYTHON_REQUIRED_USE}
"

# libtracefs automagic
COMMON_DEPEND="
	dev-libs/libfmt:=[${MULTILIB_USEDEP}]
	dev-libs/libtracefs
	dev-libs/spdlog:=[${MULTILIB_USEDEP}]
	media-libs/glfw[${MULTILIB_USEDEP}]
	media-libs/libglvnd[${MULTILIB_USEDEP}]
	sys-libs/libcap[${MULTILIB_USEDEP}]
	x11-libs/libdrm:=[${MULTILIB_USEDEP}]
	x11-libs/libXi[${MULTILIB_USEDEP}]
	x11-libs/libxkbcommon[${MULTILIB_USEDEP}]
	mangohud-next? (
		x11-libs/libxcb:=
		server? (
			dev-cpp/yaml-cpp:=
			media-libs/mesa:=
		)
	)
	X? ( x11-libs/libX11[${MULTILIB_USEDEP}] )
	wayland? ( dev-libs/wayland[${MULTILIB_USEDEP}] )
"
DEPEND="
	${COMMON_DEPEND}
	dbus? ( sys-apps/dbus[${MULTILIB_USEDEP}] )
	mangohud-next? (
		dev-libs/wayland-protocols
		dev-libs/wlr-protocols
	)
"
# busctl used at runtime for mangohud-next
RDEPEND="
	mangohud-next? ( || ( sys-apps/systemd sys-auth/elogind ) )
	${COMMON_DEPEND}
	${PYTHON_DEPS}
	plots? (
		$(python_gen_cond_dep '
			dev-python/matplotlib[${PYTHON_USEDEP}]
			dev-python/numpy[${PYTHON_USEDEP}]
		')
	)
"
BDEPEND="
	${PYTHON_DEPS}
	app-arch/unzip
	dev-util/glslang
	mangohud-next? (
		dev-util/gperf
		dev-util/wayland-scanner
	)
	$(python_gen_cond_dep '
		dev-python/mako[${PYTHON_USEDEP}]
	')
"

PATCHES=(
	"${FILESDIR}"/mangohud-0.8.5-fix-llvm.patch
)

python_check_deps() {
	python_has_version "dev-python/mako[${PYTHON_USEDEP}]"
}

src_unpack() {
	if [[ "${PV}" == "9999" ]]; then
		git-r3_src_unpack
		pushd "${S}" >/dev/null || die
		edob meson subprojects download \
			imgui implot vulkan-headers vulkan-utility-libraries $(usev mangohud-next 'basu vk-bootstrap vkroots')
		popd >/dev/null || die
	else
		unpack ${P}.tar.gz
	fi
}

src_prepare() {
	default

	# Install documents into versioned dir
	sed -i "s/'doc', 'mangohud'/'doc', '${PF}'/" data/meson.build || die
}

src_configure() {
	# ODR violations
	filter-lto

	local emesonargs=(
		$(meson_feature X with_x11)
		$(meson_feature dbus with_dbus)
		$(meson_use fex with_fex) # makes only sense for arm64
		$(meson_native_use_bool mangoapp)
		$(meson_native_use_feature plots mangoplot)
		$(meson_use mangohud-next with_mangohud_next)
		$(meson_native_use_bool server with_server)
		# tests not hooked up anymore
		-Dtests=disabled
		$(meson_feature wayland with_wayland)
		-Dappend_libdir_mangohud=true
		-Ddynamic_string_tokens=true
		-Dglibcxx_asserts=false
		-Dinclude_doc=true
		$(meson_native_true mangohudctl)
		-Duse_system_spdlog=enabled
		-Dwith_xnvctrl=disabled
		--force-fallback-for=imgui,implot
	)

	meson-multilib_src_configure
}

src_install() {
	meson-multilib_src_install --skip-subprojects

	if use plots; then
		python_optimize "${D}"
		python_fix_shebang "${D}"
	fi
}
