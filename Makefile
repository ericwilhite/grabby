.PHONY: build app run install release cert clean

build:            ## debug build
	swift build

app:              ## release build → build/Grabby.app (native arch, dev-signed)
	./scripts/bundle.sh

run: app          ## build and launch
	open build/Grabby.app

install: app      ## copy to /Applications
	rm -rf /Applications/Grabby.app
	cp -R build/Grabby.app /Applications/Grabby.app
	@echo "Installed to /Applications/Grabby.app"

release:          ## universal, hardened, zipped → build/Grabby-<version>.zip
	./scripts/release.sh

cert:             ## one-time: create + trust the "Grabby Dev" signing identity
	./scripts/make-cert.sh

clean:
	rm -rf .build build
