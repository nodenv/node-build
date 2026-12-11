release_version := $(shell grep "^NODE_BUILD_VERSION" bin/node-build | cut -d= -f2)

.PHONY: install
install:
	bash install.sh

share/man/man1/%.1: share/man/man1/%.1.adoc bin/node-build
	asciidoctor -b manpage -a version=$(release_version:v%=%) -o $@ $<
