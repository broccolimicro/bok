.PHONY: all configure gdstk googletest lib test check clean install coverage-all coverage-collect coverage-report

CMAKE ?= cmake
CTEST ?= ctest
CMAKE_BUILD_DIR ?= build-cmake
CMAKE_GENERATOR ?= Ninja
CMAKE_BUILD_TYPE ?= RelWithDebInfo
CMAKE_ARGS ?=

ifeq ($(OS),Windows_NT)
    UNAME_S := $(OS)
    BOK_EXE := bok.exe
else
    UNAME_S := $(shell uname -s)
    BOK_EXE := bok
endif

# Use + instead of spaces in the below list
LIBS = \
	lib/common \
	lib/parse \
	lib/parse_expression \
	lib/parse_prs \
	lib/parse_spice \
	lib/parse_astg \
	lib/parse_dot \
	lib/parse_gc \
	lib/parse_chp \
	lib/parse_cog \
	lib/parse_bok \
	lib/parse_verilog \
	lib/boolean \
	lib/arithmetic \
	lib/phy \
	lib/sch \
	lib/verilog \
	lib/prs \
	lib/petri \
	lib/hse \
	lib/gc \
	lib/chp \
	lib/flow \
	lib/bok \
	lib/interpret_boolean \
	lib/interpret_arithmetic \
	lib/interpret_phy \
	lib/interpret_sch \
	lib/interpret_verilog \
	lib/interpret_prs \
	lib/interpret_hse \
	lib/interpret_gc \
	lib/interpret_chp \
	lib/interpret_flow \
	lib/interpret_bok \
	bin/ckt

COVERAGE_INFOS := $(LIBS:%=%/coverage_%*.info)

MAINTAINER_NAME = "$(shell git config user.name)"
MAINTAINER_EMAIL = "$(shell git config user.email)"

all: lib
	$(CMAKE) -E copy_if_different bin/ckt/$(BOK_EXE) .

version:
	@git fetch --tags --no-recurse-submodules
	@git fetch origin $(shell git rev-list --tags --max-count=1)
	@git describe --tags --abbrev=0 | cut -c2- > VERSION

linux: lib
	mkdir -p bok-linux/usr/local/bin
	cp bin/ckt/bok bok-linux/usr/local/bin
	mkdir -p bok-linux/usr/local/share/
	cp -r tech bok-linux/usr/local/share
	mkdir -p bok-linux/DEBIAN
	mkdir -p debian
	touch debian/control
	echo "Package: bok" > bok-linux/DEBIAN/control
	cat VERSION | sed 's/\([0-9]\+\)\.\([0-9]\+\)\.\([0-9]\+\)/\1.\2-\3/g' | xargs -I{} echo "Version: {}" >> bok-linux/DEBIAN/control
	echo "Section: base" >> bok-linux/DEBIAN/control
	echo "Priority: optional" >> bok-linux/DEBIAN/control
	echo "Architecture: amd64" >> bok-linux/DEBIAN/control
	dpkg-shlibdeps -O bok-linux/usr/local/bin/bok | sed 's/.*Depends=/Depends: /g' >> bok-linux/DEBIAN/control
	echo "Maintainer: $(MAINTAINER_NAME) <$(MAINTAINER_EMAIL)>" >> bok-linux/DEBIAN/control
	echo "Description: Bok" >> bok-linux/DEBIAN/control
	echo " A programming language for quasi-delay insensitive asynchronous circuits" >> bok-linux/DEBIAN/control
	dpkg-deb --build --root-owner-group bok-linux
	rm -rf debian bok-linux

windows: lib
	mkdir -p Bok/bin
	mkdir -p Bok/share
	cp bin/ckt/bok.exe Bok/bin/bok.exe
	cp -r tech Bok/share/tech
	ldd Bok/bin/bok.exe | grep "mingw64" | sed 's/.*\/mingw64/\/mingw64/g' | sed 's/ (.*$$//g' | xargs -I{} cp {} Bok/bin
	zip -r bok-windows.zip Bok
	rm -rf Bok

macos: lib
	mkdir -p bok-macos/bin
	mkdir -p bok-macos/share
	cp bin/ckt/bok bok-macos/bin/bok
	cp -r tech bok-macos/share/tech
	tar -czvf bok-macos.tar.gz bok-macos

configure:
	@if test -f "$(CMAKE_BUILD_DIR)/CMakeLists.txt" || \
		{ test -f "$(CMAKE_BUILD_DIR)/Makefile" && ! grep -q '^# CMAKE generated file:' "$(CMAKE_BUILD_DIR)/Makefile"; }; then \
		echo "Refusing to configure CMake in a source directory: $(CMAKE_BUILD_DIR)" >&2; \
		exit 1; \
	fi
	$(CMAKE) -S . -B "$(CMAKE_BUILD_DIR)" -G "$(CMAKE_GENERATOR)" -DCMAKE_BUILD_TYPE="$(CMAKE_BUILD_TYPE)" $(CMAKE_ARGS)

lib: configure
	$(CMAKE) --build "$(CMAKE_BUILD_DIR)" --target bok
	$(CMAKE) -E copy_if_different "$(CMAKE_BUILD_DIR)/bin/ckt/$(BOK_EXE)" "bin/ckt/$(BOK_EXE)"

wasm:
	@$(foreach item,$(LIBS),echo "$(subst +, ,$(item))"; $(MAKE) VERSION="v$(shell cat VERSION)" -s $(MAKE_FLAGS) -C $(subst +, ,$(item)) wasm;)

test: configure
	$(CMAKE) --build "$(CMAKE_BUILD_DIR)"

gdstk: configure
	$(CMAKE) --build "$(CMAKE_BUILD_DIR)" --target gdstk

googletest: configure
	$(CMAKE) --build "$(CMAKE_BUILD_DIR)" --target gtest_main

coverage: coverage-collect
	genhtml coverage_merged.info --output-directory coverage_report_all

coverage-collect: coverage-build
	@rm -f coverage_merged.info
	@$(foreach item,$(LIBS), \
		echo "== Coverage: $(item) =="; \
		$(MAKE) -s $(MAKE_FLAGS) -C $(subst +, ,$(item)) coverage; \
		lcov -a coverage_merged.info \
		     -a $(item)/coverage_filtered.info \
		     -o coverage_merged.info || \
		cp $(item)/coverage_filtered.info coverage_merged.info; \
	)

coverage-build:
	@$(foreach item,$(LIBS),echo "$(subst +, ,$(item))"; $(MAKE) -s $(MAKE_FLAGS) -C $(subst +, ,$(item)) COVERAGE=1;)

check: test
	$(CTEST) --test-dir "$(CMAKE_BUILD_DIR)" --output-on-failure

clean:
	@if test -f "$(CMAKE_BUILD_DIR)/CMakeCache.txt"; then $(CMAKE) --build "$(CMAKE_BUILD_DIR)" --target clean; fi
	$(CMAKE) -E rm -f "bin/ckt/$(BOK_EXE)" "$(BOK_EXE)"
ifeq ($(UNAME_S),Darwin)
	rm -rf bok-macos bok-macos.tar.gz
endif
