# Ferramentas: ca65 e ld65 (suíte cc65) e python3
CA65     ?= ca65
LD65     ?= ld65
PYTHON   ?= python3
EMULATOR ?= fceux

BUILD := build
ROM   := $(BUILD)/nestower.nes
SRC   := $(wildcard src/*.s)
OBJ   := $(SRC:src/%.s=$(BUILD)/%.o)
INC   := $(wildcard include/*.inc)
GEN   := $(BUILD)/.generated
TOWERS := $(BUILD)/towers.chr

all: $(ROM)

$(GEN): tools/gen_assets.py tools/tiles.py tools/png.py assets/tiles.png $(wildcard assets/maps/level*.txt)
	@mkdir -p $(BUILD)
	$(PYTHON) tools/gen_assets.py assets/maps $(BUILD)
	@touch $@

$(TOWERS): tools/gen_towers.py tools/png.py tools/tiles.py assets/tower.png
	$(PYTHON) tools/gen_towers.py assets/tower.png $@

$(BUILD)/chr.o: $(TOWERS)

$(BUILD)/%.o: src/%.s $(INC) $(GEN)
	$(CA65) -g -I include -I $(BUILD) --bin-include-dir $(BUILD) -o $@ $<

$(ROM): $(OBJ) nrom.cfg
	$(LD65) -C nrom.cfg -m $(BUILD)/nestower.map -Ln $(BUILD)/nestower.lbl -o $@ $(OBJ)

run: $(ROM)
	$(EMULATOR) $(ROM)

test: $(ROM)
	$(PYTHON) tests/run_tests.py $(ROM)

clean:
	rm -rf $(BUILD)

.PHONY: all run test clean
