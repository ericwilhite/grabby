.PHONY: build app run install clean cert

build:
	swift build

app:
	./scripts/bundle.sh

run: app
	open build/Grabby.app

install: app
	rm -rf /Applications/Grabby.app
	cp -R build/Grabby.app /Applications/Grabby.app
	@echo "Installed to /Applications/Grabby.app"

clean:
	rm -rf .build build

cert:
	./scripts/make-cert.sh
