DEVICE := venu3
APP := Ikari
KEY ?= $(abspath $(CURDIR)/../developer_key)
OUTPUT := bin/$(APP).prg

.PHONY: build run simulator clean dev release

build:
	mkdir -p bin
	monkeyc -f monkey.jungle -d $(DEVICE) -o $(OUTPUT) -y "$(KEY)"

# Opens the simulator if it isn't running, then waits until it accepts apps on port 1234.
simulator:
	@nc -z 127.0.0.1 1234 2>/dev/null || { connectiq; for i in $$(seq 30); do nc -z 127.0.0.1 1234 2>/dev/null && break; sleep 1; done; }

run: simulator
	monkeydo $(OUTPUT) $(DEVICE)

dev: build run

# Optimized build without debug info, to copy onto the watch into GARMIN/APPS.
release:
	mkdir -p bin/release
	monkeyc -f monkey.jungle -d $(DEVICE) -o bin/release/$(APP).prg -y "$(KEY)" -r

clean:
	rm -rf bin gen
