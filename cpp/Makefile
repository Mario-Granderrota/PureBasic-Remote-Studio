CXX ?= g++
CPPFLAGS += -D_GNU_SOURCE
CXXFLAGS ?= -O2
CXXFLAGS += -std=c++17 -Wall -Wextra -Wpedantic -pthread
LDLIBS = -lcrypto -lz -ldl -pthread
CABECERAS := $(shell find comun nucleo1 nucleo2 recuperacion herramientas nucleo3 -name '*.hpp')
.PHONY: all test clean distribucion
all: build/remoto_core build/pbremote-cli
build:
	mkdir -p build
build/remoto_core: nucleo1/principal.cpp $(CABECERAS) | build
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) $< $(LDLIBS) -o $@
build/pbremote-cli: nucleo3/cli.cpp $(CABECERAS) | build
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) $< $(LDLIBS) -o $@
build/pruebas: pruebas/pruebas.cpp $(CABECERAS) | build
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) $< $(LDLIBS) -o $@
build/comparar_purebasic: pruebas/comparar.cpp $(CABECERAS) | build
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) $< $(LDLIBS) -o $@

build/pruebas_comunes: pruebas/comunes.cpp $(CABECERAS) | build
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) $< $(LDLIBS) -o $@

test: all build/pruebas build/pruebas_comunes
	./build/pruebas
	./build/pruebas_comunes
	./build/remoto_core verificar_arranque
	./build/remoto_core verificar_captura
distribucion: all
	./build/remoto_core distribuir "$(abspath ..)" "$(abspath build/distribucion)"
clean:
	rm -rf -- build
